# Mouse Icon Profile Builder

Replace the "Mouse Button 4" / "M4" text on your keybinds with a picture of the button.

- `/mib` (or the addon compartment button) opens the builder.
- **Add key...**, then press any mouse button, scroll the wheel, or press a key (useful when mouse software
  sends a key such as F9 for an extra button).
- Select a key on the left, click an icon on the right. Any spell bound to that key shows the icon, with
  modifiers in front (S+, C+, A+).
- Profiles are shared across your account; each character chooses which one it uses.
- Works on the main action bars, the pet bar and the stance bar. Icons turn red when out of range.

## Adding your own icons

Drop 32x32 TGA files somewhere in your AddOns folder and register them from another addon:

```lua
MouseIconBuilder.RegisterIcon("myicons:thumb", "Interface\\AddOns\\MyIcons\\thumb", "Thumb button", "My icons")
```

## Credits

Icons in `media/raton` are from Mouse Button Icons (IconosRaton) by Nico / TheVoltor, MIT License.

## Installing by hand

Download the latest release zip and extract the `MouseIconBuilder` folder into
`World of Warcraft\_forever_\Interface\AddOns` (or `_retail_`).

## Releasing

Push a version tag (for example `git tag v1.0.0 && git push --tags`). The GitHub Action packages the addon with the
BigWigs packager and uploads it to CurseForge, once the repository has a `CF_API_KEY` secret and the TOC has an
`## X-Curse-Project-ID:` line.
