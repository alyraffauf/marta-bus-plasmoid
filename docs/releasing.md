# Releasing

1. Merge the latest approved stop-name update PR, if applicable.
2. Update `KPlugin.Version` in `metadata.json` and add a matching section to `CHANGELOG.md`.
3. Run the local validation suite:

   ```bash
npm test
npm run test:qml
npm run format:check
   npm run lint:qml
   npm run package
unzip -t dist/marta-bus-arrivals-*.plasmoid
(cd dist && sha256sum --check SHA256SUMS)
   ```

4. Install the generated archive in a clean Plasma session and verify desktop, panel, popup, no-stop, stale-data, and long-label behavior.
5. Create and push an annotated tag matching metadata exactly:

   ```bash
   git tag -a vX.Y.Z -m "MARTA Bus Arrivals X.Y.Z"
   git push origin vX.Y.Z
   ```

6. GitHub Actions validates the tag, creates the package archive and `SHA256SUMS`, then publishes the GitHub Release.
7. Download the published archive, verify its checksum, and install it before announcing the release.
