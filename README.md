# signal-cli

**An aarch64 signal-cli Docker container I created for using with Hermes-Agent on an Oracle Cloud Ampere instance**

A sample docker-compose.yml:
```
services:
  signal-cli:
    image: natteverf/signal-cli
    container_name: signal-cli
    restart: unless-stopped
    init: true
    network_mode: host
    environment:
      PUID: 1000
      PGID: 1000
      LINK_NAME: linked_device_name
    command: ["daemon", "--http", "127.0.0.1:8080"]
    volumes:
      - ./signal-cli:/config

```

**Required information:**

**PUID and GUID** are the uid and gid of the user that the docker container will run as, the logged on user info can be found by typing ``id`` in a terminal.

**LINK_NAME** is the name that you want the signal-cli Linked Device to appear on your Signal account as under Linked Devices.

**Volumes** 

The volume can be changed to whatever you desire to keep the signal configuration persistant after redeploy or upgrade of the Docker Compose stack, ./signal-cli will create a folder called signal-cli in the same folder as the docker-compose.yml.

**Usage:**

**First Use:** 

``docker compose run --rm signal-cli relink`` will start the initial set up which will create a QR code, visible in the terminal, you can add to Signal under settings > Linked Device > Link a New Device and scan the QR code.
When that is complete you will see a message: ``Associated with: +01234567890``.

**Regular Use:** 

Bring up the docker compose stack using ``docker compose up -d`` to run it.

**Relinking to a new phone number:** 

Bring down the docker compose stack using ``docker compose stop`` and then repeat the First Use step to relink, once complete carry on with Regular Use.

**Optional for letting Hermes-Agent create and attach files in Signal** 

Add the following line to both signal-cli and hermes-agent containers in the docker-compose.yml to provide a shared path that is identical inside both containers:

    volumes:
      - ./hermes-files:/shared
      
Create the host directory before starting the stack (Docker would otherwise create it root-owned). ./hermes-files is relative to the directory containing the compose file:

`mkdir -p ./hermes-files`

`sudo chown 1000:1000 ./hermes-files`

Assuming that 1000:1000 is the PUID and GUID from above and needs to be the same in the hermes agent container.
Make sure to inform the hermes-agent that /shared is the path that is visible to both file systems to be able to attach files in Signal.
