// expect: screen "/" (src/pages/index.tsx); icon system lucide-react
import { Search } from "lucide-react";
export default function Home() {
  return (
    <main className="p-4 bg-gray-50 text-gray-900">
      {/* expect above: space system 4, color system gray-50 and gray-900 */}
      {/* expect next: size system text-2xl, weight system font-semibold, radius system rounded-lg */}
      <h1 className="text-2xl font-semibold rounded-lg">Library</h1>
      {/* expect next: size literal 13px, space literal 7px, color literal #f4f4f4 */}
      <p className="text-[13px] p-[7px] bg-[#f4f4f4]">Nothing here yet</p>
      {/* expect next: color literal #777777 (a JS style object) */}
      <div style={{ color: "#777" }} />
      {/* expect next: icon literal inline svg */}
      <svg viewBox="0 0 24 24" />
      {/* expect next: the theme keys brand and card used once each; motion system duration-200 and ease-out */}
      <button className="bg-brand rounded-card duration-200 ease-out">Add</button>
    </main>
  );
}
