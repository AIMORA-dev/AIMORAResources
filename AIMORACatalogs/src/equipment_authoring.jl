# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

"""Versioned authoring declarations consumed by Studio's compact Project materializer."""
const EQUIPMENT_AUTHORING = (
    (id = "aimora://catalog/system/power.step_voltage_source@1.0.0",
     label = "Step voltage source", category = "source", model = "asset.step_voltage_source",
     symbol = "power.step_voltage_source", terminals = ("positive", "negative"),
     parameters = (("step_voltage", "1", "V"),), prefix = "V"),
    (id = "aimora://catalog/system/passive.resistor@1.0.0",
     label = "Resistor", category = "passive", model = "asset.resistor",
     symbol = "passive.resistor", terminals = ("in", "out"),
     parameters = (("resistance", "1.5811", "ohm"),), prefix = "R"),
    (id = "aimora://catalog/system/passive.inductor@1.0.0",
     label = "Inductor", category = "passive", model = "asset.inductor",
     symbol = "passive.inductor", terminals = ("in", "out"),
     parameters = (("inductance", "0.005", "H"),), prefix = "L"),
    (id = "aimora://catalog/system/passive.shunt_capacitor@1.0.0",
     label = "Capacitor", category = "passive", model = "asset.shunt_capacitor",
     symbol = "passive.shunt_capacitor", terminals = ("bus", "return"),
     parameters = (("capacitance", "0.000005", "F"),), prefix = "C"),
    (id = "aimora://catalog/system/power.ground@1.0.0",
     label = "Circuit reference (ground)", category = "grounding", model = "asset.circuit_reference",
     symbol = "power.ground", terminals = ("connection",), parameters = (), prefix = "G"),
    (id = "aimora://catalog/system/network.cable@1.0.0",
     label = "Power cable", category = "cable", model = "asset.power_cable",
     symbol = "network.cable", terminals = ("from", "to"),
     parameters = (("length", "100", "m"),), prefix = "W"),
)
