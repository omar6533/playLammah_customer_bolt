// Apple In-App Purchase redemption and account deletion.
//
// Games bought in the iOS app are credited here, never by the app itself:
// the app sends the StoreKit 2 signed transaction (JWS), we verify Apple's
// signature, and credit each transaction id exactly once.

const fs = require('node:fs');
const path = require('node:path');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const logger = require('firebase-functions/logger');
const { SignedDataVerifier, Environment } = require('@apple/app-store-server-library');

const BUNDLE_ID = 'com.play.playLammh';
const APP_APPLE_ID = 6759056786;
const APPLE_ROOT_CAS = [fs.readFileSync(path.join(__dirname, 'certs', 'AppleRootCA-G3.cer'))];

/** Product id used for a package when the admin didn't set one explicitly. */
function defaultProductId(gamesCount) {
  return `${BUNDLE_ID}.games${gamesCount}`;
}

const verifiers = {};
function verifierFor(environment) {
  if (!verifiers[environment]) {
    verifiers[environment] = new SignedDataVerifier(
      APPLE_ROOT_CAS,
      true,
      environment,
      BUNDLE_ID,
      environment === Environment.PRODUCTION ? APP_APPLE_ID : undefined,
    );
  }
  return verifiers[environment];
}

/** The JWS payload's claimed environment, used only to pick the verifier. */
function claimedEnvironment(jws) {
  try {
    const payload = JSON.parse(Buffer.from(jws.split('.')[1], 'base64url').toString('utf8'));
    return payload.environment === Environment.PRODUCTION ? Environment.PRODUCTION : Environment.SANDBOX;
  } catch (_) {
    throw new HttpsError('invalid-argument', 'Malformed transaction.');
  }
}

async function gamesForProduct(productId) {
  const snap = await getFirestore().collection('packages').get();
  for (const doc of snap.docs) {
    const d = doc.data();
    const games = Number(d.games_count) || 0;
    if (games > 0 && (d.apple_product_id || defaultProductId(games)) === productId) {
      return { packageId: doc.id, title: d.title_ar || '', games };
    }
  }
  // iOS packages are App Store Connect products named <bundle>.games<N>; the
  // product id comes from Apple's verified transaction, so N can be trusted.
  const m = productIdGames(productId);
  return m ? { packageId: productId, title: `${m} games (App Store)`, games: m } : null;
}

/** Games in a `<bundle>.games<N>` product id, or 0. */
function productIdGames(productId) {
  const m = new RegExp(`^${BUNDLE_ID.replace(/\./g, '\\.')}\\.games(\\d{1,3})$`).exec(productId || '');
  const n = m ? Number(m[1]) : 0;
  return n > 0 && n <= 100 ? n : 0;
}

exports.redeemApplePurchase = onCall({ cors: true, maxInstances: 10 }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const jws = String((request.data && request.data.jws) || '');
  if (!jws) throw new HttpsError('invalid-argument', 'Missing transaction.');

  let tx;
  try {
    tx = await verifierFor(claimedEnvironment(jws)).verifyAndDecodeTransaction(jws);
  } catch (e) {
    logger.warn('Apple transaction failed verification', { uid, status: e.status, message: e.message });
    throw new HttpsError('permission-denied', 'Transaction could not be verified.');
  }
  if (tx.revocationDate) throw new HttpsError('failed-precondition', 'Transaction was refunded.');

  const pkg = await gamesForProduct(tx.productId);
  if (!pkg) {
    logger.error('No package matches Apple product', { productId: tx.productId });
    throw new HttpsError('not-found', 'Unknown product.');
  }

  const db = getFirestore();
  const games = pkg.games * (Number(tx.quantity) || 1);
  const txRef = db.collection('apple_transactions').doc(String(tx.transactionId));
  const userRef = db.collection('user_profiles').doc(uid);

  const result = await db.runTransaction(async (t) => {
    const [existing, user] = await Promise.all([t.get(txRef), t.get(userRef)]);
    if (existing.exists) return { alreadyRedeemed: true, games: 0 };
    if (!user.exists) throw new HttpsError('failed-precondition', 'Profile not found.');

    t.set(txRef, {
      user_id: uid,
      product_id: tx.productId,
      games_count: games,
      environment: tx.environment,
      original_transaction_id: String(tx.originalTransactionId || ''),
      created_at: FieldValue.serverTimestamp(),
    });
    t.update(userRef, { available_games: FieldValue.increment(games) });

    const payRef = db.collection('payment_transactions').doc();
    t.set(payRef, {
      id: payRef.id,
      user_id: uid,
      user_email: user.get('email') || '',
      user_name: user.get('name') || '',
      user_mobile: user.get('mobile') || '',
      package_id: pkg.packageId,
      package_title: pkg.title,
      games_count: games,
      // Apple reports the price in milli-units of the storefront currency.
      amount_in_halalas: tx.price != null ? Math.round(Number(tx.price) / 10) : null,
      currency: tx.currency || null,
      invoice_id: `apple_${tx.transactionId}`,
      payment_status: 'completed',
      payment_method: 'apple_iap',
      created_at: FieldValue.serverTimestamp(),
      metadata: { environment: tx.environment, product_id: tx.productId },
    });
    return { alreadyRedeemed: false, games };
  });

  logger.info('Apple purchase redeemed', { uid, transactionId: tx.transactionId, ...result });
  return result;
});

/** Lets a signed-in user permanently delete their own account (App Store 5.1.1(v)). */
exports.deleteAccount = onCall({ cors: true, maxInstances: 10 }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const db = getFirestore();

  const games = await db.collection('games').where('user_id', '==', uid).get();
  const refs = [db.collection('user_profiles').doc(uid), ...games.docs.map((d) => d.ref)];
  for (let i = 0; i < refs.length; i += 400) {
    const batch = db.batch();
    refs.slice(i, i + 400).forEach((r) => batch.delete(r));
    await batch.commit();
  }
  await getAuth().deleteUser(uid);
  logger.info('Account deleted', { uid, games: games.size });
  return { deleted: true };
});

exports._internal = { defaultProductId, productIdGames, claimedEnvironment, verifierFor };
