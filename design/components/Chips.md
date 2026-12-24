# Chips

Tag chips label facilities; filter chips drive the map; selection tiles are options inside the filter sheet.

## Usage

- **Tag chip:** the color at 12% as its fill and 30% as its outline,
  `--radius-md`, `.text-label-small`, optional 14px icon. The color is its text
  color, so eligibility uses `--color-primary-text`, services
  `--color-tertiary-text`, and a request's status `--color-secondary` — never a
  brand or category color.
- **Edit status:** a tag chip that always has its icon: Pending `schedule`
  `--color-secondary`, Approved `check` `--color-primary-text`, Declined `close`
  `--color-tertiary-text`.
- **Filter chip:** at least 48px tall, `.text-body-large`, `--color-card`
  fill, 1px `--color-outline` border, `--radius-md`, `--shadow-card`. Selected,
  it fills `--color-secondary` and its label goes to 600. One that needs an
  account looks the same with a leading 20px lock — never faded. The chip that
  opens the filter sheet fills `--color-primary-container` and says "Filters"
  beside its icon.
- **Selection tile** (an option in the filter sheet): at least 48px tall,
  `--radius-sm`, 1px `--color-outline`, `.text-body-large`. Selected: a 2px
  `--color-primary` outline, a 12% tint of it, a 600 label in
  `--color-primary-text`, and a leading check mark — state shows in shape, not
  just color.
