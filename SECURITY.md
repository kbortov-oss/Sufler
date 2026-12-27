# Security

Please report vulnerabilities privately through GitHub's "Report a vulnerability" (Security tab), not in a public issue. Do not include real recordings or transcripts in a report.

Scope worth reporting: anything that makes Sufler send audio or text off the Mac, write outside its data folder, execute content from a transcript or a cards file, or expose the window during screen sharing.

Known boundaries:

- The app is ad-hoc signed and built from source; it is not notarized.
- Meeting speech is untrusted input for any agent you connect. Sufler itself never executes it; the agent prompt in [docs/agent.md](docs/agent.md) tells the agent not to either, but prompt-level rules are not a security boundary. Limit the agent's permissions.
- Recordings are stored unencrypted in the data folder with owner-only permissions; protect them with FileVault.
