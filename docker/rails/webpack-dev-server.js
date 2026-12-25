// Also writes the assets to public/packs. Rails serves them from there, also while webpack starts
const { existsSync, readFileSync, readdirSync, unlinkSync } = require('fs')
const config = require(`${process.cwd()}/config/webpack/development`)

const packs = config.output.path
const readManifest = () => existsSync(`${packs}/manifest.json`) ? readFileSync(`${packs}/manifest.json`, 'utf8') : ''
const lastManifest = readManifest()

const removeOldAssets = () => {
  for (const dir of ['css', 'js'].map(name => `${packs}/${name}`).filter(existsSync)) {
    readdirSync(dir).filter(file => !lastManifest.includes(file)).forEach(file => unlinkSync(`${dir}/${file}`))
  }
}

// The browser does not reload after the first compilation, but the page can contain the last assets
const reloadIfAssetsChanged = (app, server, compiler) => {
  let first = true
  compiler.hooks.done.tap('ReloadIfAssetsChanged', () => {
    if (first && readManifest() !== lastManifest) server.sockWrite(server.sockets, 'content-changed')
    first = false
  })
}

if (lastManifest) removeOldAssets()
config.devServer.writeToDisk = true
config.devServer.after = reloadIfAssetsChanged

module.exports = config
