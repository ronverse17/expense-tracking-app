# Paisa

A small, private, local-first monthly finance tracker. It uses Python's standard library for the local server and SQLite, so no Node.js installation or third-party packages are required.

## Requirements

- Python 3.11 or newer. The supported runtime is recorded in `pyproject.toml`.
- A modern web browser.
- No third-party Python packages, Node.js, or npm packages are required.

If Python is missing, install it from the [official Python downloads page](https://www.python.org/downloads/) first. `requirements.txt` is kept for package tracking; it currently has no packages to install.

## Start the app

On Windows, double-click `start_paisa.vbs` for a windowless launch. It starts the local server if needed and opens Paisa in your default browser. To create a desktop shortcut, right-click `start_paisa.vbs` and choose **Show more options → Send to → Desktop (create shortcut)**. The server runs without a console window and stops automatically shortly after the last Paisa tab closes. If the browser exits unexpectedly, the server stops after 30 minutes without a page heartbeat.

You can still double-click `run.bat` to launch from a visible command window when troubleshooting. Startup and server output is saved under `data/launcher.log`, `data/server.stdout.log`, and `data/server.stderr.log`.

To start the server manually, open PowerShell in this folder and run:

```powershell
python server.py
```

There are no third-party Python dependencies, so `pip install -r requirements.txt` is not needed.

When started manually, open <http://127.0.0.1:8765> in your browser.

The SQLite database is created at `data/finance.db` the first time the server starts. It stays in this project folder. Back up that file to preserve your data. CSV export downloads the selected month's entries.

## Features

- Month and Monday-to-Sunday week dashboard for income, net expenses, savings, and category breakdowns
- Transaction dates are recorded so weekly totals use the actual spending date; entries default to the selected month or week
- Signed expenses, so reimbursements reduce category spending
- Persistent categories, with safe removal from active use when the current month's category total is zero; history remains available
- One global bank-statement checkpoint
- Local SQLite persistence and CSV export
- Separate frontend modules for API access, formatting, rendering, and interactions

## Data and privacy

The local server binds to `127.0.0.1`, so the app is intended for use on this computer. No account or cloud service is involved. The Google Fonts stylesheet is an optional visual enhancement; the page has local system font fallbacks.
