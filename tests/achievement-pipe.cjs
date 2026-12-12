// Optional Windows end-to-end check. Run outside a sandbox that denies named-pipe writes.
const net = require('net'), cp = require('child_process'), path = require('path'), fs = require('fs'), assert = require('assert/strict');
async function session(install, data, selfTest) {
  const name = '\\\\.\\pipe\\RecompLauncher-DKTest-' + process.pid + '-' + Date.now();
  const messages = [], sockets = new Set();
  const server = net.createServer(socket => {
    sockets.add(socket); socket.on('close', () => sockets.delete(socket)); socket.on('error', () => {});
    let input = '';
    socket.setEncoding('utf8');
    socket.on('data', text => {
      input += text; let end;
      while ((end = input.indexOf('\n')) >= 0) {
        const message = JSON.parse(input.slice(0, end)); input = input.slice(end + 1); messages.push(message);
        if (message.t === 'hello') socket.write(JSON.stringify({ t: 'list', achievements: [], leaderboards: [] }) + '\n');
      }
    });
  });
  await new Promise((ok, no) => { server.once('error', no); server.listen(name, ok); });
  const env = { ...process.env, RECOMPLAUNCHER: '1', RECOMPLAUNCHER_DATA: data, RL_SESSION: name };
  delete env.RL_ACH_TEST;
  const child = cp.spawn(path.join(install, 'DonkeyKong.exe'), selfTest ? ['--headless', '--', '--self-test'] : ['--headless', '--quit-after', '60'], { env, stdio: ['ignore', 'pipe', 'pipe'], cwd: require('os').tmpdir() });
  let errors = ''; child.stdout.resume(); child.stderr.on('data', bytes => { errors += bytes; });
  const timer = setTimeout(() => child.kill(), 60000);
  const code = await new Promise((ok, no) => { child.once('error', no); child.once('close', ok); });
  clearTimeout(timer); for (const socket of sockets) socket.destroy(); await new Promise(ok => server.close(ok));
  assert.equal(code, 0, errors); return messages;
}
(async () => {
  const install = path.resolve(process.argv[2]), data = path.resolve(process.argv[3]);
  const messages = await session(install, data, true);
  fs.writeFileSync(path.join(data, 'pipe-messages.json'), JSON.stringify(messages, null, 2));
  assert.ok(messages.some(m => m.t === 'hello' && m.version === '1.1.0'), 'SDK hello missing');
  assert.equal(new Set(messages.filter(m => m.t === 'event').map(m => m.name)).size, 16, 'Incomplete event delivery');
  const casual = messages.findIndex(m => m.t === 'casual'), first = messages.findIndex(m => m.t === 'event');
  assert.ok(casual >= 0 && casual < first, 'Debug events preceded Casual');
  assert.ok(messages.some(m => m.t === 'save_loaded'));
  assert.ok(messages.some(m => m.t === 'lboard' && m.value === 12345));
  const clean = await session(install, data, false);
  assert.ok(clean.some(m => m.t === 'hello') && !clean.some(m => m.t === 'casual'), 'Clean startup must remain eligible');
  console.log('WINDOWS PIPE TEST PASSED');
})().catch(error => { console.error(error); process.exitCode = 1; });
