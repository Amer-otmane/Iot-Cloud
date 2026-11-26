# Repository Guidelines

## Project Structure & Module Organization

`SecureIoT-progress.html` is the current project artifact: a self-contained, three-slide presentation covering the SecureIoT overview, technology stack, and team plan. It contains CSS in `<style>`, an inline SVG logo sprite, slide markup under `#deck`, and JavaScript navigation at the end. There are no separate source, test, or asset directories. Azure, Terraform, Docker, and MQTT components described in the slides are planned architecture; their implementations are not present here.

## Build, Test, and Development Commands

No dependency installation or build step is required. Open `SecureIoT-progress.html` directly in a browser, or serve the repository locally:

```sh
python3 -m http.server 8000 --bind 127.0.0.1
```

Visit `http://127.0.0.1:8000/SecureIoT-progress.html`. Stop the server with `Ctrl+C`. Use the browser's Print / Save as PDF command to export the slides; print styles target one slide per page. No automated test, formatter, or linter commands are configured.

## Coding Style & Naming Conventions

Use two-space indentation for new HTML nesting and JavaScript blocks. Follow the existing compact CSS style, JavaScript semicolons, and double-quoted strings. Reuse `:root` design tokens such as `--accent` and existing classes such as `.slide`, `.tile`, and `.foot`. Name SVG symbols `i-<tool>` and reference them with `<use href="#i-tool">`. Keep assets embedded to preserve offline operation. Avoid reformatting imported SVG paths. When changing slide counts, update footers and introductory comments together.

## Testing Guidelines

Validation is manual; there is no test framework, test naming convention, or coverage threshold. After changes:

- Review every slide for clipped text, missing icons, and alignment at different window sizes.
- Check arrow buttons, keyboard navigation, Home/End, and fullscreen using `F`.
- Load `#2` and `#3` directly and verify the selected slide.
- Confirm offline rendering, a clean browser console, and three correctly paginated slides in print preview.

## Commit & Pull Request Guidelines

Git history is unavailable in this checkout, so no established commit convention can be verified. Use short, imperative subjects, for example `Fix stack slide alignment`. Keep changes focused. PR descriptions should explain the change, link a relevant issue when available, and record manual checks. Include screenshots for visual changes and PDF previews when print layout changes.
