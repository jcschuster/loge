import { element } from "./form.js";

const dots = (kinds, palette) =>
  element("span", { className: "kinds" }, ...kinds.map((kind) => dot(kind, palette)));

const dot = (kind, palette) =>
  element("span", { className: `kind kind-${palette.indexOf(kind) % 4}`, title: kind });

export function menu(choices, push) {
  const palette = [...new Set(choices.flatMap((c) => c.kinds))];
  const button = element("button", { type: "button", className: "input menu-button" });
  const query = element("input", { type: "search", className: "input", placeholder: "Filter by name or tag" });
  const entries = element("ul", { className: "menu-entries" });
  const panel = element("div", { className: "menu", hidden: true }, query, entries);
  const legend = element(
    "span",
    { className: "legend" },
    ...palette.map((kind) => element("span", { className: "legend-entry" }, dot(kind, palette), kind))
  );

  const choose = (value) => {
    panel.hidden = true;
    push(value);
  };

  const items = choices.map((c) => {
    const entry = element(
      "button",
      { type: "button", className: "menu-entry" },
      element("span", { className: "menu-name", textContent: c.value }),
      dots(c.kinds, palette),
      element("span", { className: "menu-tags", textContent: c.tags.join(" · ") })
    );
    entry.addEventListener("click", () => choose(c.value));
    return { choice: c, item: element("li", {}, entry) };
  });
  entries.append(...items.map(({ item }) => item));

  const shown = () => items.filter(({ item }) => !item.hidden);

  query.addEventListener("input", () => {
    const text = query.value.toLowerCase();
    for (const { choice, item } of items)
      item.hidden = ![choice.value, ...choice.tags].some((x) => x.toLowerCase().includes(text));
  });

  query.addEventListener("keydown", (event) => {
    if (event.key === "Escape") panel.hidden = true;
    if (event.key === "Enter" && shown().length > 0) choose(shown()[0].choice.value);
  });

  button.addEventListener("click", () => {
    panel.hidden = !panel.hidden;
    if (panel.hidden) return;
    query.value = "";
    query.dispatchEvent(new Event("input"));
    query.focus();
  });

  return {
    button,
    legend,
    panel,
    assign(value) {
      const chosen = choices.find((c) => c.value === value);
      button.replaceChildren(
        element("span", { textContent: value ?? "" }),
        ...(chosen ? [dots(chosen.kinds, palette)] : [])
      );
      for (const { choice, item } of items) item.classList.toggle("menu-chosen", choice.value === value);
    },
  };
}
