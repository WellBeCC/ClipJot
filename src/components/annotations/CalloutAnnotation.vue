<script setup lang="ts">
import { computed } from "vue"
import type { CalloutAnnotation } from "../../types/annotations"
import { getContrastTextColor } from "../../utils/contrast"

const props = defineProps<{
  annotation: CalloutAnnotation
}>()

const textColor = computed(() =>
  getContrastTextColor(props.annotation.fillColor),
)
</script>

<template>
  <g
    :transform="`translate(${annotation.x}, ${annotation.y})${annotation.rotation ? ` rotate(${annotation.rotation})` : ''}`"
  >
    <circle
      :r="annotation.radius"
      :fill="annotation.fillColor"
      :stroke="annotation.strokeColor"
      :stroke-width="annotation.strokeWidth"
    />
    <text
      text-anchor="middle"
      dominant-baseline="central"
      :fill="textColor"
      :font-size="annotation.radius"
      font-family="system-ui, -apple-system, sans-serif"
      font-weight="bold"
      style="pointer-events: none; user-select: none"
    >
      {{ annotation.number }}
    </text>
  </g>
</template>
