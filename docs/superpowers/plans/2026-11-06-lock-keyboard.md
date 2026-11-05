# Lock keyboard repair

Goal: restore password locking after autologin and touch input after Omarchy updates.

- [ ] Reproduce the failed keyboard installation against the current lock files.
- [ ] Replace package patching in `bin/yoga-lock-keyboard` with a user plugin clone;
      refresh it from installed Omarchy during the existing post-update hook.
- [ ] Update the recovery check and autostart caller; never skip locking silently.
- [ ] Check installation/update/refusal while locked with an isolated shell test,
      then render and exercise the real keyboard in an isolated QML surface.
- [ ] Apply locally with backups, verify lock IPC and configuration, review,
      commit and integrate into `origin/main` as required by this repository.

Keep PAM, SDDM policy and `/usr/share/omarchy` unchanged. Only restart the shell
while unlocked. A user-entered account password remains the final unlock check.
