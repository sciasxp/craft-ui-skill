<!-- Each "expect" comment names what the next code line must produce; "none" means no hit. -->
<!-- The row has a right-click action and no menu: expect one R24 on the @contextmenu line. -->
<template>
  <!-- expect F4 click-on-static -->
  <li class="row" @click="open" @contextmenu.prevent="remove">{{ item.name }}</li>
</template>
<style scoped>
/* expect F8 viewport-height */
.page { min-height: 100vh; }
/* expect none: dvh follows the mobile browser bars */
.page { min-height: 100dvh; }
</style>
