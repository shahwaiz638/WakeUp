// Sends pushes when a shared alarm changes:
//  - to the owner's phone, so the alarm is scheduled even if the app is closed
//  - to the setter, when the owner switches the alarm off
const { onDocumentWritten } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

const SETTER_FIELDS = ['hour', 'minute', 'days', 'label', 'puzzle', 'difficulty'];

async function sendTo(uid, message) {
  const db = getFirestore();
  const userRef = db.collection('users').doc(uid);
  const tokens = ((await userRef.get()).data() || {}).fcmTokens || [];
  if (tokens.length === 0) return;
  const result = await getMessaging().sendEachForMulticast({ tokens, ...message });
  // Forget tokens of phones that no longer have the app.
  const dead = [];
  result.responses.forEach((r, i) => {
    const code = r.error && r.error.code;
    if (
      code === 'messaging/registration-token-not-registered' ||
      code === 'messaging/invalid-registration-token'
    ) {
      dead.push(tokens[i]);
    }
  });
  if (dead.length > 0) {
    await userRef.update({ fcmTokens: FieldValue.arrayRemove(...dead) });
  }
}

function formatTime(hour, minute) {
  const h = hour % 12 === 0 ? 12 : hour % 12;
  return `${h}:${String(minute).padStart(2, '0')} ${hour < 12 ? 'AM' : 'PM'}`;
}

exports.onSharedAlarmWrite = onDocumentWritten('sharedAlarms/{id}', async (event) => {
  const before = event.data.before.exists ? event.data.before.data() : null;
  const after = event.data.after.exists ? event.data.after.data() : null;
  const alarm = after || before;
  if (!alarm) return;

  // Did the setter create, change, re-enable or delete it?
  const setterChanged =
    !before ||
    !after ||
    SETTER_FIELDS.some((f) => JSON.stringify(before[f]) !== JSON.stringify(after[f])) ||
    (after.enabled && !before.enabled);

  if (setterChanged) {
    await sendTo(alarm.ownerUid, {
      data: { type: 'sync' },
      android: { priority: 'high' },
      apns: {
        headers: { 'apns-priority': '5', 'apns-push-type': 'background' },
        payload: { aps: { 'content-available': 1 } },
      },
    });
  }

  // Did the owner switch it off?
  if (before && after && !before.turnedOffByOwner && after.turnedOffByOwner) {
    const owner = (await getFirestore().collection('users').doc(after.ownerUid).get()).data() || {};
    await sendTo(after.setterUid, {
      notification: {
        title: `${owner.name || 'Your partner'} turned off an alarm`,
        body: `The ${formatTime(after.hour, after.minute)} alarm you set was switched off.`,
      },
    });
  }
});
