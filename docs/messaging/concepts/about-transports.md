---
title: About transports
doc_type: concept
product: messaging
topics: transports, networking
authors: LordGhostX, fryorcraken
owner: logos
doc_version: 1
slug: transports
sidebar_position: 4
---

# About transports

#### Understand how nodes move data between peers and which transports suit each environment.

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

[Transports](../../get-started/glossary.md#transport) help move data packets across a network by establishing connections between peers. They define the rules and protocols to ensure efficient network transmission, routing, and data delivery. [Logos Delivery](../../get-started/glossary.md#logos-delivery) is a transport-agnostic framework that allows developers to choose and support multiple protocols according to their requirements.

## The basics

- Transports move data packets between peers and define how the network transmits, routes, and delivers data.
- Logos Delivery is transport-agnostic, so developers choose the protocols that suit their requirements.
- The [recommended transports](#recommended-transports) vary by environment, from QUIC for service nodes to secure WebSocket for browsers.

## Recommended transports

For Logos Delivery nodes, the following transports are recommended:

- **QUIC**: By default, Logos Delivery nodes use QUIC for communication. Service nodes should employ QUIC for listening to and connecting with other nodes. TCP is used as a fallback transport only.
- **Secure WebSocket**: In browser environments, secure WebSocket is used. Service nodes are encouraged to set up SSL certificates to enable incoming connections from browsers and serve them securely.

:::info
Logos Delivery ensures compatibility and improved communication capabilities by following these recommended transports.
:::
