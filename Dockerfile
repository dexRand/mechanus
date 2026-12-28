# syntax=docker/dockerfile:1
# MECHANUS on your own computer. The installation steps are not here: they are in ansible/,
# the same ones used for a real machine, without those that make no sense in a container.
FROM ubuntu:24.04

RUN apt-get update -qq \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends ansible-core \
 && rm -rf /var/lib/apt/lists/*

COPY . /mechanus
WORKDIR /mechanus
RUN ansible-playbook -i localhost, -c local ansible/playbook.yml \
      -e mechanus_dir=/mechanus -e mechanus_service=false --tags base,opencode,config,agents \
 && rm -rf /var/lib/apt/lists/*

# Your project belongs to your user, not to root: without this git refuses it.
RUN git config --system safe.directory '*' \
 && mkdir -p /root/.config/git && touch /root/.config/git/config

WORKDIR /workspace
EXPOSE 4096
ENTRYPOINT ["/mechanus/docker/entrypoint.sh"]
