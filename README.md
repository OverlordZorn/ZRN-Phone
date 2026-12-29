# ZRN Phone {version}

Adds a mobile phone in the style of the late 90s to Arma 3. Requires [CBA_A3](https://github.com/CBATeam/CBA_A3) and [ACE3](https://github.com/acemod/ACE3).

> [!WARNING]
> Work in progress, there is only a development version yet.

**Preview:** https://youtu.be/8Bf24MY8Dlw

- Every phone has its own number. Call other players, write text messages with T9 or the keyboard, and save contacts.
- Missions can register numbers that run code when they are called or get a message, call players, send messages, place phones in objects and set up areas without reception. By script or with modules.
- Apps: Alarm, Timer, Snake. Addons and missions can add their own applications, ringtones and voice systems by config.
- Voice calls with ACRE2 and TFAR, tracking with Crows Electronic Warfare. These parts are only loaded together with the other mod.

## Documentation
- [Mobile Phone](docs/phone.md) for players
- [Phone Framework](docs/framework.md) for mission makers and addons

## Known limits
- Voice calls with ACRE2 need a version with [voice links](https://github.com/IDI-Systems/acre2/pull/1476).
- Voice calls with TFAR use its intercom.

<!-- workshop-skip -->
## Development
- `hemtt check` checks the mod, `hemtt launch` starts it with the test mission.
- `hemtt publish` updates the development version on the Steam Workshop (`.hemtt\publish.toml`).
<!-- /workshop-skip -->

## License
[GPL-2.0](LICENSE), like ACE3. Code and macros of ACE3 are used.

The code was written with the help of AI (Claude Code), and the picture of the phone was made with an AI image generator.
