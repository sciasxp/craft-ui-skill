<!-- Each "expect" comment names what the next code line must produce; "none" means no hit. -->
<!-- The long-press action also sits in a menu: expect no R24 in this file. -->
<script>
  // expect none
  import { useLongPress } from "./gestures";
</script>
<!-- expect F4 click-on-static -->
<div on:click={select} use:useLongPress={remove}>{item}</div>
<div role="menu"><button on:click={remove}>Delete</button></div>
