# AutoScout24 Trends

A car listing analytics platform that scrapes vehicle data from AutoScout24.ch, stores it in a PostgreSQL database, and provides a web interface to visualize trends and insights.

![AutoScout24 Trends frontpage](demo.png)

## Overview

This project consists of two main components:

1. **[Crawler](crawler/README.md)** — A Scrapy-based web scraper that extracts car listings from AutoScout24
2. **[Frontend](frontend/README.md)** — A Next.js web application that visualizes the collected data with charts and analytics

The system enables users to track car listings over time, analyze pricing trends, monitor availability, and compare historical data across different searches.

Both components read the same PostgreSQL database and the same Cloudflare R2 bucket; `crawler/SCHEMA.sql` is the contract between them. Setup instructions live in each component's README.

Repository conventions and architecture notes for contributors — human or agent — are in [AGENTS.md](AGENTS.md).

## Features

- **Automated Web Scraping**: Bypasses anti-bot protections using SeleniumBase CDP mode
- **Database Storage**: Persists car, seller, and search configuration data in PostgreSQL
- **Photo Archival**: Downloads and stores all seller-uploaded listing photos in Cloudflare R2 (WebP, deduplicated)
- **Screenshot Capture**: Takes full-page screenshots of car listings, compressed and stored in R2
- **Data Visualization**: Interactive charts and tables for analyzing trends
- **Price History**: Tracks every price change per vehicle across crawls, with the full change timeline per listing
- **Image Lightbox**: Full-screen viewer for screenshots and listing photos with keyboard navigation
- **Search Management**: Configure and manage searches from the web UI, including per-search screenshot and photo toggles
- **Run History**: Every crawl is recorded with its stats and a pass/fail verdict, browsable and filterable in the UI
- **Storage Housekeeping**: Storage usage charts, retention-based image cleanup, and on-demand reconciliation of the database against R2

## Running it on a server

On Linux, `make install-service` runs the frontend as a systemd user service and the crawler every day with a systemd timer. Run it from a login shell that has the crawler's requirements (Chromium, Xvfb, pyenv's Python 3.14 and uv, see the [crawler README](crawler/README.md#installation)), Node.js and pnpm on its `PATH`.

```bash
git clone https://github.com/nyg/autoscout24-trends.git ~/.local/opt/autoscout24-trends
cd ~/.local/opt/autoscout24-trends
mkdir -p -m 700 "${XDG_CONFIG_HOME:-$HOME/.config}/autoscout24-trends"
cp crawler/.env.example "${XDG_CONFIG_HOME:-$HOME/.config}/autoscout24-trends/env"
chmod 600 "${XDG_CONFIG_HOME:-$HOME/.config}/autoscout24-trends/env"
```

Fill in that `env` file, which both components read. `HOST` and `PORT` set where the frontend listens, `127.0.0.1` and `3000` by default. The frontend has no login: anyone who reaches it can delete searches, runs and images, so open it to other machines only on a network you trust. Then:

```bash
make install-service
```

This installs both components' dependencies, builds the frontend, starts `autoscout24-trends-frontend.service`, and enables `autoscout24-trends-crawler.timer`, which runs `crawler/run-spiders.sh` every day at 21:30. Both run at boot without a login (the target enables lingering for your user). They get the `PATH` and XDG directories of the shell that ran `make install-service`, since the systemd user manager sets neither.

To crawl at another time, run `systemctl --user edit autoscout24-trends-crawler.timer` and add:

```ini
[Timer]
OnCalendar=
OnCalendar=*-*-* 06:00
```

`make crawl` starts a crawl now, `make status` shows both services and the next crawl, and `make logs` follows their output; the crawler also keeps its own log in `$XDG_STATE_HOME/autoscout24-trends/`. `make uninstall-service` removes them. To update, `git pull`, then `make install-service` again.
