### Security

- `deploy`: a run's public log and summary list only the resources its plan changes and the action, never a value, and the apply's log leaves out resource IDs and output values. Every plan with changes, a pull request's and the drift check's too, is kept for one day as an encrypted artifact, which the owner reads in full before approving the apply.
