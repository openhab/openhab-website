<script setup lang="ts">
import { getCurrentInstance, nextTick, onMounted, onUnmounted, watch } from 'vue'
import { useRoute } from 'vitepress'

const route = useRoute()
const instance = getCurrentInstance()
let animationFrame: number | undefined

function normalizePath(pathname: string) {
  let normalized = new URL(pathname, window.location.origin).pathname
  normalized = normalized
    .replace(/\.html$/, '')
    .replace(/\/index$/, '')
    .replace(/\/+$/, '')

  return normalized || '/'
}

function getSidebarElement() {
  const root = instance?.vnode.el
  const rootElement = root instanceof Element
    ? root
    : root?.parentElement

  return rootElement?.closest('aside')
}

async function scrollActiveLinkIntoView() {
  await nextTick()

  if (typeof window === 'undefined') return

  if (animationFrame !== undefined) {
    window.cancelAnimationFrame(animationFrame)
  }

  animationFrame = window.requestAnimationFrame(() => {
    const sidebar = getSidebarElement()
    if (!sidebar) return

    const activePath = normalizePath(route.path)
    const activeLink = Array.from(
      sidebar.querySelectorAll<HTMLAnchorElement>('a[href]')
    ).find((link) => {
      const href = link.getAttribute('href')
      if (!href) return false

      const url = new URL(href, window.location.origin)
      return url.origin === window.location.origin
        && normalizePath(url.pathname) === activePath
    })

    activeLink?.scrollIntoView({ block: 'center', inline: 'nearest' })
  })
}

watch(() => route.path, scrollActiveLinkIntoView)
onMounted(scrollActiveLinkIntoView)
onUnmounted(() => {
  if (animationFrame !== undefined) {
    window.cancelAnimationFrame(animationFrame)
  }
})
</script>

<template></template>
