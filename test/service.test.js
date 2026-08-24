const assert = require('node:assert/strict');
const { after, before, test } = require('node:test');

const {
  createServer,
  loadConfig,
  pollAll,
  pollService,
  startPolling,
} = require('../service');

let server;
let baseUrl;

before(async () => {
  server = createServer();
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  await new Promise((resolve) => server.close(resolve));
});

test('HTTP GET /hello returns Hello as plain text', async () => {
  const response = await fetch(`${baseUrl}/hello`);

  assert.equal(response.status, 200);
  assert.match(response.headers.get('content-type'), /^text\/plain/);
  assert.equal(await response.text(), 'Hello');
});

test('HTTP unknown path returns 404', async () => {
  const response = await fetch(`${baseUrl}/missing`);

  assert.equal(response.status, 404);
});

test('configuration uses documented defaults', () => {
  assert.deepEqual(loadConfig({}), {
    service2Url: 'http://localhost:8082',
    service3Url: 'http://localhost:8083',
    pollIntervalSeconds: 5,
    port: 8081,
  });
});

test('configuration reads environment variables and removes trailing slashes', () => {
  assert.deepEqual(loadConfig({
    SERVICE_2_URL: 'http://service-2:9002/',
    SERVICE_3_URL: 'https://service-3.example///',
    POLL_INTERVAL_SECONDS: '2.5',
    PORT: '9001',
  }), {
    service2Url: 'http://service-2:9002',
    service3Url: 'https://service-3.example',
    pollIntervalSeconds: 2.5,
    port: 9001,
  });
});

test('configuration rejects invalid polling intervals', () => {
  for (const value of ['0', '-1', 'abc']) {
    assert.throws(
      () => loadConfig({ POLL_INTERVAL_SECONDS: value }),
      /POLL_INTERVAL_SECONDS/,
    );
  }
});

test('configuration rejects invalid ports and service URLs', () => {
  for (const value of ['0', '65536', '1.5', 'abc']) {
    assert.throws(() => loadConfig({ PORT: value }), /PORT/);
  }
  assert.throws(() => loadConfig({ SERVICE_2_URL: '' }), /SERVICE_2_URL/);
  assert.throws(() => loadConfig({ SERVICE_3_URL: 'ftp://example.com' }), /SERVICE_3_URL/);
});

test('poll service appends /hello and logs a successful response', async () => {
  const messages = [];
  const requestedUrls = [];
  const fetchImpl = async (url) => {
    requestedUrls.push(url);
    return new Response('Hello from peer', { status: 200 });
  };

  await pollService('Service 2', 'http://service-2:8082', {
    fetchImpl,
    logger: { info: (message) => messages.push(message), error: () => {} },
  });

  assert.deepEqual(requestedUrls, ['http://service-2:8082/hello']);
  assert.match(messages[0], /Service 2.*200.*Hello from peer/);
});

test('poll service logs HTTP errors without throwing', async () => {
  const errors = [];

  await pollService('Service 3', 'http://service-3:8083', {
    fetchImpl: async () => new Response('Unavailable', { status: 503 }),
    logger: { info: () => {}, error: (message) => errors.push(message) },
  });

  assert.match(errors[0], /Service 3.*503.*Unavailable/);
});

test('poll service logs network errors without throwing', async () => {
  const errors = [];

  await pollService('Service 2', 'http://service-2:8082', {
    fetchImpl: async () => { throw new Error('connection refused'); },
    logger: { info: () => {}, error: (message) => errors.push(message) },
  });

  assert.match(errors[0], /Service 2.*connection refused/);
});

test('poll all attempts both services when the first poll throws', async () => {
  const calls = [];
  const errors = [];
  const pollFn = async (name) => {
    calls.push(name);
    if (name === 'Service 2') throw new Error('unexpected failure');
  };

  await pollAll({ service2Url: 'http://two', service3Url: 'http://three' }, {
    pollFn,
    logger: { error: (message) => errors.push(message) },
  });

  assert.deepEqual(calls, ['Service 2', 'Service 3']);
  assert.match(errors[0], /Service 2.*unexpected failure/);
});

test('start polling runs immediately and returns a stoppable timer', async () => {
  let rounds = 0;
  const timer = startPolling({ pollIntervalSeconds: 60 }, {
    pollAllFn: async () => { rounds += 1; },
  });

  await new Promise((resolve) => setImmediate(resolve));
  clearInterval(timer);
  assert.equal(rounds, 1);
});
