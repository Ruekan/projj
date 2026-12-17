// Project-local Godot MCP client. The active project follows this repository.
const fs = require('node:fs')
const path = require('node:path')
const { createRequire } = require('node:module')
const project = path.resolve(__dirname, '../lowborn')

async function withGodot(run, readOnly = true) {
  const config = JSON.parse(fs.readFileSync(path.join(project, '.mcp.json'), 'utf8'))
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
      const response = await client.callTool({ name, arguments: args }, undefined, {timeout: 10000})
      const data = JSON.parse(response.content[0].text)
      if (response.isError || data.success === false) {
        throw new Error(name + ': ' + (data.error || data.code || 'MCP error'))
      }
      return data
    }
    const info = await call('project_get_settings', { prefix: 'application/config/name' })
    if (!JSON.stringify(info).includes('Lowborn')) throw new Error('Unexpected Godot project')
    return await run(call)
  } finally {
    await client.close()
  }
}

module.exports = { withGodot }

if (require.main === module) {
  const [name = 'scene_get_tree', input, mode] = process.argv.slice(2)
  const args = input === '-' ? fs.readFileSync(0, 'utf8') : input
  withGodot(call => call(name, JSON.parse(args || '{}')), mode !== '--write')
    .then(data => console.log(JSON.stringify(data)))
    .catch(error => { console.error(error.message); process.exitCode = 1 })
}
