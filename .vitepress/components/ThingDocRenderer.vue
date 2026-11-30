<template>
  <div class="rendered" v-html="rendered" />
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { withBase } from 'vitepress'

const rendered = ref('Please wait...')
const backlink = `<p><a href="${withBase('/addons/bindings/zwave/doc/things.html')}">← Back to the list of supported things</a></p>`

onMounted(async () => {
  try {
    const MarkdownIt = (await import('markdown-it')).default
    const md = new MarkdownIt()
    // The device docs are served as static files by the website, so they match the docs version
    const baseUrl = withBase('/zwave-devices')

    const urlParams = new URLSearchParams(window.location.search)
    let url = ''
    const thingTypeUID = urlParams.get('thingTypeUID')

    if (thingTypeUID) {
      const thingUIDParts = thingTypeUID.split('_')
      const manufacturer = thingUIDParts.shift()
      const model = thingUIDParts.map((part, idx) => (idx > 0 ? parseInt(part, 10) : part)).join('_')
      url = `${baseUrl}/${manufacturer}/${model}.md`
    } else {
      const manufacturer = urlParams.get('manufacturer') || ''
      const file = (urlParams.get('file') || '').replace('.html', '.md')
      url = `${baseUrl}/${manufacturer}/${file}`
    }

    const resp = await fetch(url)
    if (resp.status >= 300) {
      rendered.value = backlink + md.utils.escapeHtml(`Cannot render ${url}: ${resp.statusText}`)
    } else {
      let text = await resp.text()
      text = text.replace(/---[\s\S]*?.*%}/gm, '')
      // Place the backlink to the things list under the heading of the device doc
      const html = md.render(text)
      rendered.value = html.includes('</h1>') ? html.replace('</h1>', '</h1>' + backlink) : backlink + html
    }
  } catch (e: any) {
    rendered.value = backlink + `Cannot render: ${e?.message || e}`
  }
})
</script>

<style scoped>
.rendered :deep(h1:first-child) {
  font-family: 'Open Sans', sans-serif;
  font-weight: 400;
}
</style>
