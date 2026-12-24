FROM ubuntu:24.04@sha256:534baea6a22c03a63003dbc8dbe78fe34bc0d7e595d9a9dc9834884ff530eb55
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends build-essential automake libtool libtool-bin libltdl-dev libncurses-dev libbsd-dev zlib1g-dev libbz2-dev python3 tcpdump ca-certificates flex bison file && rm -rf /var/lib/apt/lists/*
WORKDIR /work
