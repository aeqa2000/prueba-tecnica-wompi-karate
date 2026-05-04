function fn() {
  var config = {
    baseUrl: karate.properties['baseUrl'] || 'https://api-sandbox.co.uat.wompi.dev/v1',
    publicKey: karate.properties['publicKey'] || 'pub_stagtest_g2u0HQd3ZMh05hsSgTS2lUV8t3s4mOt7',
    privateKey: karate.properties['privateKey'] || 'prv_stagtest_5i0ZGIGiFcDQifYsXxvsny7Y37tKqFWg',
    eventsKey: karate.properties['eventsKey'] || 'stagtest_events_2PDUmhMywUkvb1LvxYnayFbmofT7w39N',
    integrityKey: karate.properties['integrityKey'] || 'stagtest_integrity_nAIBuqayW70XpUqJS4qf4STYiISd89Fp',
    currency: 'COP',
    amountInCents: 150000,
    customerEmail: 'qa.wompi@example.com'
  };

  karate.configure('connectTimeout', 30000);
  karate.configure('readTimeout', 30000);

  return config;
}