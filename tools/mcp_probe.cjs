// Called only by mcp_probe.py inside its private project copy.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const { setTimeout: delay } = require('node:timers/promises')
const { withGodot, parseEnvelope } = require('./godot_mcp.cjs')

const env = process.env
const tmp = path.dirname(__dirname)
const game = path.join(tmp, 'lowborn')
const projectName = 'Lowborn-' + path.basename(tmp)
const scene = 'res://scenes/a02.tscn'

function verifyInstance(runtime = false) {
  assert.match(path.basename(tmp), /^lowborn-mcp-[\w-]{8}$/)
  assert.equal(tmp, env.APPDATA)
  assert.equal(game, env.GODOT_MCP_PROJECT_PATH)
  assert.equal(fs.realpathSync(game), fs.realpathSync('.'))
  const registry = path.join(tmp, 'godot-mcp-toolkit/projects.json')
  const entries = JSON.parse(fs.readFileSync(registry, 'utf8')).by_path
  const entry = entries[game.replaceAll('\\', '/').toLowerCase()]
  assert.equal(entry?.pid, Number(env.LOWBORN_EDITOR_PID))
  assert.equal(entry.port, Number(env.GODOT_MCP_EDITOR_PORT))
  const relative = path.relative(tmp, fs.realpathSync(entry.token_path))
  assert.ok(!path.isAbsolute(relative) && !relative.startsWith('..'))
  assert.equal(path.basename(relative), 'mcp_token')
  if (runtime) {
    assert.equal(entry.runtime_port, Number(env.GODOT_MCP_RUNTIME_PORT))
    assert.ok(entry.runtime_pid > 0)
  }
}

function failure(error, stage) {
  const code = error.code || error.name
  const blocked = /UNSUPPORTED|CONNECT_FAILED|READ_ONLY|RUNTIME_WINDOW_MINIMIZED/.test(code)
  if (process.exitCode !== 1) process.exitCode = blocked ? 2 : 1
  console.log(blocked ? 'BLOCKIERT MCP' : 'FEHLER MCP', error.tool || stage, code)
}

async function probe(call) {
  verifyInstance()
  console.log('OK MCP project_get_settings, Projektname, Pfad, Editor-PID und Authentifizierung')
  const first = await call('scene_get_tree')
  assert.ok(first.tree.includes('res://scenes/a01.tscn'))
  assert.equal(parseEnvelope(first.tree).name, 'A01')
  console.log('OK MCP scene_get_tree A01')
  verifyInstance()
  await call('scene_open', { file_path: scene })
  const second = await call('scene_get_tree')
  assert.ok(second.tree.includes(scene))
  assert.equal(parseEnvelope(second.tree).name, 'A02')
  console.log('OK MCP scene_open A02 und scene_get_tree')
  try {
    const log = await call('editor_get_console', { source: 'buffer', limit: 10 })
    assert.equal(log.source, 'buffer')
    const entries = parseEnvelope(log.entries)
    assert.ok(Array.isArray(entries) && entries.length > 0)
    console.log('OK MCP editor_get_console, Einträge:', entries.length)
  } catch (error) {
    failure(error, 'editor_get_console')
  }

  async function frozen() {
    const { variables } = await call('runtime_get_script_vars', { node_path: '/root/A02' })
    return variables.find(v => v.name === 'frozen')?.value
  }

  async function checkInput() {
    assert.equal(await frozen(), false)
    console.log('OK MCP runtime_get_script_vars frozen=false')
    verifyInstance(true)
    await call('input_simulate', { events: [true, false].map(pressed => ({
      event_type: 'key', event_data: { keycode: 32, pressed }, delay_after_ms: 100
    })) })
    assert.equal(await frozen(), true)
    console.log('OK MCP input_simulate Leertaste, frozen=true')
  }

  verifyInstance()
  let started = false
  try {
    let start = await call('game_start', { scene_path: 'current', if_running: 'fail' })
    started = true
    if (!start.runtime_ready) {
      start = await call('game_start', { if_running: 'return', runtime_poll: true })
    }
    assert.equal(start.runtime_ready, true)
    verifyInstance(true)
    console.log('OK MCP game_start A02, Runtime verbunden')
    await checkInput().catch(error => failure(error, 'runtime_get_script_vars / input_simulate'))
    verifyInstance(true)
    const { image } = await call('runtime_screenshot', { image_detail: 'full' })
    const png = Buffer.from(image, 'base64')
    assert.equal(png.subarray(0, 8).toString('hex'), '89504e470d0a1a0a')
    const w = png.readUInt32BE(16)
    const h = png.readUInt32BE(20)
    assert.ok(w >= 248 && h >= 168 && w * 168 === h * 248 && png.length > 2048)
    console.log('OK MCP runtime_screenshot PNG ' + w + 'x' + h + ', ' + png.length + ' Bytes')
  } catch (error) {
    failure(error, started ? 'Runtime' : 'game_start')
  } finally {
    verifyInstance()
    const stopped = await call('game_stop')
    if (started) assert.equal(stopped.was_running, true)
    await delay(300)
    const again = await call('game_stop')
    assert.equal(again.was_running, false)
    console.log('OK MCP game_stop, Stillstand bestätigt')
  }
}

async function main() {
  verifyInstance()
  await withGodot(probe, false, projectName)
}

main().catch(error => failure(error, 'Prüfablauf'))
