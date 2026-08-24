const http = require('node:http');

function parseServiceUrl(value, variableName) {
  if (typeof value !== 'string' || value.trim() === '') {
    throw new Error(`${variableName} must be a non-empty HTTP or HTTPS URL`);
  }

  const normalized = value.trim().replace(/\/+$/, '');
  let url;
  try {
    url = new URL(normalized);
  } catch {
    throw new Error(`${variableName} must be a valid HTTP or HTTPS URL`);
  }
  if (!['http:', 'https:'].includes(url.protocol)) {
    throw new Error(`${variableName} must be a valid HTTP or HTTPS URL`);
  }
  return normalized;
}

function loadConfig(env = process.env) {
  const intervalValue = env.POLL_INTERVAL_SECONDS ?? '5';
  const portValue = env.PORT ?? '8081';
  const pollIntervalSeconds = Number(intervalValue);
  const port = Number(portValue);

  if (!Number.isFinite(pollIntervalSeconds) || pollIntervalSeconds <= 0) {
    throw new Error('POLL_INTERVAL_SECONDS must be a number greater than 0');
  }
  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error('PORT must be an integer from 1 to 65535');
  }

  return Object.freeze({
    service2Url: parseServiceUrl(env.SERVICE_2_URL ?? 'http://localhost:8082', 'SERVICE_2_URL'),
    service3Url: parseServiceUrl(env.SERVICE_3_URL ?? 'http://localhost:8083', 'SERVICE_3_URL'),
    pollIntervalSeconds,
    port,
  });
}

function createServer() {
  return http.createServer((request, response) => {
    if (request.method === 'GET' && request.url === '/hello') {
      const body = 'Hello';
      response.writeHead(200, {
        'Content-Type': 'text/plain; charset=utf-8',
        'Content-Length': Buffer.byteLength(body),
      });
      response.end(body);
      return;
    }

    response.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
    response.end('Not Found');
  });
}

async function pollService(name, baseUrl, options = {}) {
  const fetchImpl = options.fetchImpl ?? fetch;
  const logger = options.logger ?? console;
  const url = `${baseUrl}/hello`;

  try {
    const response = await fetchImpl(url, { signal: AbortSignal.timeout(3000) });
    const body = await response.text();
    if (!response.ok) {
      logger.error(`[poll] ${name} (${url}) returned HTTP ${response.status}: ${body}`);
      return;
    }
    logger.info(`[poll] ${name} (${url}) returned HTTP ${response.status}: ${body}`);
  } catch (error) {
    logger.error(`[poll] ${name} (${url}) is not reachable: ${error.message}`);
  }
}

async function pollAll(config, options = {}) {
  const pollFn = options.pollFn ?? pollService;
  const logger = options.logger ?? console;
  const targets = [
    ['Service 2', config.service2Url],
    ['Service 3', config.service3Url],
  ];

  for (const [name, url] of targets) {
    try {
      await pollFn(name, url, { logger });
    } catch (error) {
      logger.error(`[poll] ${name} failed unexpectedly: ${error.message}`);
    }
  }
}

function startPolling(config, options = {}) {
  const pollAllFn = options.pollAllFn ?? pollAll;
  const runRound = () => {
    Promise.resolve(pollAllFn(config)).catch((error) => {
      console.error(`[poll] Polling round failed unexpectedly: ${error.message}`);
    });
  };

  runRound();
  return setInterval(runRound, config.pollIntervalSeconds * 1000);
}

function main() {
  let config;
  try {
    config = loadConfig();
  } catch (error) {
    console.error(`[config] ${error.message}`);
    process.exitCode = 1;
    return;
  }

  const server = createServer();
  const pollingTimer = startPolling(config);

  server.listen(config.port, () => {
    console.info(`[server] Service 1 listening on http://localhost:${config.port}`);
    console.info(`[server] GET http://localhost:${config.port}/hello`);
    console.info(`[poll] Polling every ${config.pollIntervalSeconds} second(s)`);
  });
  server.on('error', (error) => {
    console.error(`[server] Could not start: ${error.message}`);
    clearInterval(pollingTimer);
    process.exitCode = 1;
  });

  const shutdown = () => {
    clearInterval(pollingTimer);
    server.close(() => process.exit(0));
  };
  process.once('SIGINT', shutdown);
  process.once('SIGTERM', shutdown);
}

if (require.main === module) {
  main();
}

module.exports = { createServer, loadConfig, main, pollAll, pollService, startPolling };
