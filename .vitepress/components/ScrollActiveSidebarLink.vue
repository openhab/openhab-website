<script setup lang="ts">
import { nextTick, onMounted, onUnmounted, watch } from 'vue'
import { useData } from 'vitepress'

const { page } = useData()
let animationFrame: number | undefined

async function scrollActiveLinkIntoView() {
  await nextTick()

  if (typeof window === 'undefined') return

  if (animationFrame !== undefined) {
    window.cancelAnimationFrame(animationFrame)
  }

  animationFrame = window.requestAnimationFrame(() => {
    document
      .querySelector<HTMLAnchorElement>('.VPSidebarItem.is-active > .item > .link')
      ?.scrollIntoView({ block: 'center' })
  })
}

watch(() => page.value.relativePath, scrollActiveLinkIntoView)
onMounted(scrollActiveLinkIntoView)
onUnmounted(() => {
  if (animationFrame !== undefined) {
    window.cancelAnimationFrame(animationFrame)
  }
})
</script>

<template></template>
