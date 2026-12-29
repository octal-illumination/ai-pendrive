# Note: This code is purely AI-generated.
FROM docker.io/gentoo/stage3@sha256:b9fdc2fde5005e888c7a1a04bd788c5c92dc542625bd46429e82e83c0ab099e3
RUN emerge-webrsync || emerge --sync; emerge --ask=n dev-util/catalyst
