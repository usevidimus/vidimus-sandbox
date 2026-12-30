# Vidimus sandbox

A complete Vidimus on your machine with one command: the server, Postgres, a sign-in provider with sample users, and two sample projects with their API keys. For trying the SDKs; nothing here is for production.

You need Docker.

```sh
docker compose up
```

The output ends with the address, the sample users and the keys:

- The server and the approval pages are at `http://127.0.0.1:8080`.
- `maker@example.com`, `checker1@example.com` and `checker2@example.com` all have the password `password`.
- The project `hello` needs one approval; `payments` needs both checkers.

The keys stay the same until you remove the sandbox's data. To print them again, ready to paste:

```sh
docker compose logs --no-log-prefix vidimus
```

To stop, press `Ctrl-C`. To start from nothing, with new keys:

```sh
docker compose down -v
```

Ports 8080 and 5556 must be free on your machine.
