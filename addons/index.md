---
title: "Add-ons"
docFooter: false
prev: false
next: false
initial_gallery:
  binding:
    title: "Bindings"
    description: "Bindings integrate physical hardware, external systems and web services in openHAB."
    featured: ["astro", "bluetooth", "homekit", "hue", "knx", "kodi", "matter", "mqtt", "nest", "shelly", "sonos", "tradfri", "zigbee", "zwave"]
  io:
    title: "System Integrations"
    description: "System integrations expose openHAB to external systems."
    featured: ["homekit", "mcp", "openhabcloud", "yamlcomposer"]
  automation:
     title: "Automation"
     description: "Automation add-ons extend the functionality of the rule engine, such as additional choices of scripting languages."
     featured: ["jsscripting", "jrubyscripting", "pythonscripting", "groovyscripting"]
  persistence:
    title: "Data Persistence"
    description: "Persistence services allow openHAB to store time series data for history-based actions or statistics."
    featured: ["rrd4j", "mapdb", "influxdb", "jdbc"]
  transform:
    title: "Data Transformation"
    description: "Transformations are used to translate between technical and human-readable values for items."
    featured: ["jsonpath", "map", "regex"]
  voice:
    title: "Voice"
    description: "These add-ons provide voice enabling features, such as text-to-speech, speech-to-text etc."
    featured: ["microwakewordks", "whisperstt", "voskstt", "pipertts"]
  ui:
    title: "User Interface"
    description: "These add-ons allow users to interact with openHAB using additional user interfaces."
    featured: ["basic", "habpanel", "habot", "cometvisu"]
    all: true
head:
  - - meta
    - property: og:title
      content: openHAB Add-ons
  - - meta
    - property: og:description
      content: a vendor and technology agnostic open source automation software for your home
---

<h1 class="welcome">Add-on Reference</h1>

<style>
h1.welcome {
  font-family: 'Open Sans', sans-serif;
  font-weight: 300;
  font-size: 36pt;
  margin-bottom: 2rem;
}
</style>

<AddonSearch />
