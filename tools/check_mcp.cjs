const { withGodot } = require('./godot_mcp.cjs')

withGodot(async call => {
  console.log('project_get_settings OK')
  const tree = JSON.stringify(await call('scene_get_tree'))
  for (const expected of ['res://scenes/a01.tscn', 'Walker', 'AnimationPlayer']) {
    if (!tree.includes(expected)) throw new Error('scene_get_tree missing ' + expected)
  }
  console.log('scene_get_tree OK')
}).catch(error => { console.error(error.message); process.exitCode = 1 })
