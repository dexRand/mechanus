# Docker

```bash
git clone https://github.com/dexRand/mechanus.git && cd mechanus
WORKSPACE=~/my-project docker compose up
```

- `WORKSPACE` is your project, or the folder with your projects. The agents work there.
- Instead of writing the variables every time: `cp .env.example .env` and fill it in.
- The page opens only from this computer: http://localhost:4096. Another port: `PORT=5000`.
- `docker compose up -d` keeps it running; `docker compose logs` shows the password again.

**The key.** Set `DEEPSEEK_API_KEY` and start again: the agents move from the free model to DeepSeek.
Other models: `docker compose exec mechanus /mechanus/install.sh model`.

**GitHub.** To let it open pull requests: `docker compose exec mechanus gh auth login`, then
`docker compose exec mechanus gh auth setup-git`.

**Update.** `git pull && docker compose up --build`. Sessions, settings and password stay.

**Remove everything.** `docker compose down --volumes`. Your project is not touched.

## Good to know

- The tests of your projects run inside the container. Docker itself is not available in there, on
  purpose: with it an agent could control your whole computer.
- On Linux the files the agents create belong to root. To take them back:
  `sudo chown -R $USER ~/my-project`.
