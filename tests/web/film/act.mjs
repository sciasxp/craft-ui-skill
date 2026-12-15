export default async (page) => {
  await page.getByRole("button", { name: "Save" }).click();
};
