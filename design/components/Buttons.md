# Buttons

One filled button per screen leads; everything else steps down to outlined or text.

## Usage

- **Buttons:** at least 48px tall (never a fixed height), `--radius-sm`,
  `.text-label-large`. Primary fills `--color-primary`, in onboarding as
  everywhere else; secondary is a 1px `--color-primary` outline with a
  `--color-primary-text` label; text buttons are bare in
  `--color-primary-text`. Destructive ones are text in `--color-error`, or
  filled with it when they confirm.
- **Disabled button:** its content at 38% on a faint fill. A control that only
  needs an account is never disabled: it keeps full contrast, carries a lock,
  and offers sign-in.
- **Focused button:** a 2px `--color-focus-ring` ring, 2px outside the button.
