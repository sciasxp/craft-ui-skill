import { motion } from "framer-motion";
// Each "expect" comment names what the next code line must produce; "none" means no hit.
// The file animates with motion.div and never reads reduced motion: expect one F7 on the motion.div line.
// R17 is one line per file: expect it at the style padding line, 3 literals, values 8, 12px, 20px.
export function Card({ item, onOpen, onDelete }: Props) {
  return (
    <motion.div animate={{ x: 100 }} style={{ padding: 8, borderRadius: "12px" }}>
      {/* expect F4 click-on-static */}
      <div className="row" onClick={onOpen}>{item.name}</div>
      {/* expect none: a real button */}
      <button type="button" onClick={onOpen}>Open</button>
      {/* expect F4 link-as-button */}
      <a onClick={onOpen}>Open</a>
      {/* expect F4 img-alt (the tag spans two lines; reported on its first) */}
      <img
        src={item.cover} />
      {/* expect none: alt is empty on purpose for a decorative image */}
      <img src="/divider.svg" alt="" />
      {/* expect F10 placeholder */}
      <p>Lorem ipsum dolor sit amet</p>
      {/* expect F10 placeholder */}
      <h2>Title</h2>
      {/* expect F11 emoji */}
      <span>🔥 Streak</span>
      {/* expect F14 tab-order */}
      <input tabIndex={3} />
      {/* expect F14 hover-only */}
      <div className="opacity-0 group-hover:opacity-100">actions</div>
      {/* expect none: the reveal also answers focus */}
      <div className="opacity-0 group-hover:opacity-100 group-focus-within:opacity-100">actions</div>
      {/* expect F1 color-literal */}
      <div className="bg-[#1e1e2e] p-[20px]">x</div>
      {/* expect F2 fixed-font */}
      <p className="text-[13px]">x</p>
      {/* expect R1 gradient */}
      <header className="bg-gradient-to-r from-purple-500 to-blue-500" />
      {/* expect R4 glow */}
      <div className="shadow-purple-500/50 shadow-lg" />
      {/* expect R8 caps-tracking */}
      <span className="uppercase tracking-widest">New</span>
      {/* expect R16 weight */}
      <h1 className="font-light">Hello</h1>
      {/* expect R18 filler */}
      <button>Get Started</button>
      {/* expect R13 loop */}
      <span className="animate-pulse" />
      {/* expect none: a spinner that conveys loading */}
      <span className="animate-spin" aria-label="Loading" />
    </motion.div>
  );
}

export function useShortcuts() {
  // expect F13 shortcut-collision
  useHotkeys("mod+w", closeTab);
  // expect F16 silent-failure
  save().catch(() => {});
  // expect F16 silent-failure
  try { save(); } catch {}
  // expect none: the failure is shown
  save().catch((e) => toast.error(e.message));
  console.log("🔥 debug"); // expect none: an emoji in a log line is not an icon
}
