// Project-local Godot MCP client. The active project follows this repository.
const fs = require('node:fs')
const path = require('node:path')
const { createRequire } = require('node:module')
const project = path.resolve(__dirname, '../lowborn')

function parseEnvelope(value) {
  const body = /^<untrusted-([0-9a-f]+) [^>]+>\n(.*)\n<\/untrusted-\1>$/.exec(value)
  if (!body) throw new Error('Unexpected MCP envelope')
  return JSON.parse(body[2])
}

async function withGodot(run, readOnly = true, expectedName = 'Lowborn') {
  const config = JSON.parse(fs.readFileSync(path.join(project, '.mcp.json'), 'utf8').replace(/^\uFEFF/, ''))
  const server = config.mcpServers['godot-mcp-toolkit']
  const bridge = server.args[0]
  if (!fs.existsSync(path.join(project, 'project.godot')) || !fs.existsSync(bridge)) {
    throw new Error('Godot project or MCP bridge missing. See docs/ENVIRONMENT.md.')
  }
  const local = createRequire(bridge)
  const { Client } = local('@modelcontextprotocol/sdk/client/index.js')
  const { StdioClientTransport } = local('@modelcontextprotocol/sdk/client/stdio.js')
  const client = new Client({ name: 'lowborn', version: '1.0' })
  const env = { ...process.env, ...server.env, GODOT_MCP_PROJECT_PATH: project }
  if (readOnly || process.env.GODOT_MCP_READ_ONLY === '1') env.GODOT_MCP_READ_ONLY = '1'
  const transport = new StdioClientTransport({
    command: process.execPath, args: [bridge], cwd: project, env
  })
  try {
    await client.connect(transport)
    const call = async (name, args = {}) => {
      try {
        const timeout = name === 'game_start' ? 20000 : 10000
        const response = await client.callTool({ name, arguments: args }, undefined, { timeout })
        const message = response.content.find(c => c.type === 'text')
        const image = response.content.find(c => c.type === 'image' && c.mimeType === 'image/png')
        const data = message ? JSON.parse(message.text) : {}
        if (response.isError || data.success === false || (!message && !image)) {
          const error = new Error(name + ': ' + (data.error || data.code || 'MCP error'))
          error.code = data.code
          throw error
        }
        if (image) data.image = image.data
        return data
      } catch (error) {
        error.tool = name
        throw error
      }
    }
    const info = await call('project_get_settings', { prefix: 'application/config/name' })
    if (parseEnvelope(info.settings)['application/config/name'] !== expectedName) {
      throw new Error('Unexpected Godot project')
    }
    return await run(call)
  } finally {
    await client.close()
  }
}

module.exports = { withGodot, parseEnvelope }

if (require.main === module) {
  const [name = 'scene_get_tree', input, mode] = process.argv.slice(2)
  const args = input === '-' ? fs.readFileSync(0, 'utf8') : input
  withGodot(call => call(name, JSON.parse(args || '{}')), mode !== '--write')
    .then(data => console.log(JSON.stringify(data)))
    .catch(error => { console.error(error.message); process.exitCode = 1 })
}
