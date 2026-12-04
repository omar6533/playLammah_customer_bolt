const test = require('node:test');
const assert = require('node:assert');
const crypto = require('node:crypto');
const { Environment } = require('@apple/app-store-server-library');
const { _internal } = require('./purchases');

const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');

test('default product id follows the bundle id', () => {
  assert.strictEqual(_internal.defaultProductId(5), 'com.play.playLammh.games5');
});

test('picks the verifier from the claimed environment', () => {
  assert.strictEqual(_internal.claimedEnvironment(`x.${b64({ environment: 'Production' })}.y`), Environment.PRODUCTION);
  assert.strictEqual(_internal.claimedEnvironment(`x.${b64({ environment: 'Sandbox' })}.y`), Environment.SANDBOX);
  assert.throws(() => _internal.claimedEnvironment('not-a-jws'));
});

test('rejects a transaction not signed by Apple', async () => {
  const { privateKey } = crypto.generateKeyPairSync('ec', { namedCurve: 'P-256' });
  const header = b64({ alg: 'ES256', x5c: ['AAAA', 'BBBB', 'CCCC'] });
  const payload = b64({
    bundleId: 'com.play.playLammh', productId: 'com.play.playLammh.games5',
    transactionId: '1', environment: 'Sandbox', signedDate: Date.now(),
  });
  const sig = crypto.sign('sha256', Buffer.from(`${header}.${payload}`), { key: privateKey, dsaEncoding: 'ieee-p1363' });
  const forged = `${header}.${payload}.${sig.toString('base64url')}`;
  await assert.rejects(_internal.verifierFor(Environment.SANDBOX).verifyAndDecodeTransaction(forged));
});

test('games are read from App Store product ids', () => {
  const { productIdGames } = require('./purchases')._internal;
  assert.equal(productIdGames('com.play.playLammh.games3'), 3);
  assert.equal(productIdGames('com.play.playLammh.games10'), 10);
  assert.equal(productIdGames('com.play.playLammh.games0'), 0);
  assert.equal(productIdGames('com.play.playLammhXgames5'), 0);
  assert.equal(productIdGames('com.other.app.games5'), 0);
  assert.equal(productIdGames('com.play.playLammh.games1000'), 0);
});
