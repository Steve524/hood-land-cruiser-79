# Working on the Land Cruiser 79

- Ship only `land_cruiser_79/`. Keep the mod ID, dealer ID and vehicle scene path stable for saves. Use the game's dealership for payment and delivery. Never grant a vehicle on load.
- Check the local HOOD vehicle API and controller when updating game compatibility. Keep game files read-only and out of Git. Never commit saves, local paths, user names, logs, credentials or third-party reference images.
- Keep the mesh original. Units are metres, +Z is forward and the wheel names bind to HOOD physics. Collision boxes live in `body.gd` as `HULL`.
- Keep the centre of mass over the middle of the wheelbase. The van's default makes this truck roll over in a full-lock turn at top speed.
- Check smoke changes from the driver's seat at speed, not only from outside. The chase camera rides inside the plume.
- Copy the mod as described in the README. Test in a disposable solo world with saving disabled. Check the dealer listing and test distance, insufficient funds, payment, delivery, entry, driving, smoke, tailgate, locker and cargo. Stop the test game afterward.
- Keep the preview and each `docs/workshop/` clip under 1 MB. Bump the version for releases. Get maintainer approval before publishing to Steam Workshop.
