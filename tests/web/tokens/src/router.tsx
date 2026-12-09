// expect: screens /settings and /book/:id
const routes = [
  { path: "/settings", element: <Settings /> },
];
const book = <Route path="/book/:id" element={<Book />} />;
