winding_kv = [132.0, 33.0]  # high side, low side
impedance_percent = 10.5
test_rating_mva = 100.0
magnetizing_percent = 0.8
magnetizing_rating_mva = 100.0
original_loss_kw = 420.0
changed_loss_kw = 500.0

using AIMORA
using AIMORA.TransformerParameters
println((julia_version=VERSION, aimora_version=pkgversion(AIMORA)))

function winding_model(loss_kw; rating_mva=test_rating_mva)
    test = TransformerShortCircuitCase(
        1, winding_kv, [Float64(loss_kw)], [impedance_percent],
        [rating_mva], magnetizing_percent, magnetizing_rating_mva,
        [(:H1, :H0), (:X1, :X0)])
    model = transformer_short_circuit_parameters(test)
    model.physical_checks_passed || error("Check the transformer test data")
    return model
end

base = winding_model(original_loss_kw)
display(base.impedance_matrix_ohm)
display(base.admittance_matrix_s)

function high_side_ohm(model)
    high, low = model.input.winding_voltages_kv
    return (high / low) / model.admittance_matrix_s[1, 2]
end

changed = winding_model(changed_loss_kw)
z1 = high_side_ohm(base)
z2 = high_side_ohm(changed)
println((original_ohm=real(z1), changed_ohm=real(z2),
         difference_ohm=real(z2)-real(z1)))
println((original_magnitude_ohm=abs(z1), changed_magnitude_ohm=abs(z2)))
