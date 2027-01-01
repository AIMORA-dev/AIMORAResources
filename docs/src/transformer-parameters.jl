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

function winding_model(loss_kw)
    test = TransformerShortCircuitCase(
        1, winding_kv, [Float64(loss_kw)], [impedance_percent],
        [test_rating_mva], magnetizing_percent, magnetizing_rating_mva,
        [(:H1, :H0), (:X1, :X0)])
    model = transformer_short_circuit_parameters(test)
    model.physical_checks_passed || error("Check the transformer test data")
    return model
end

base = winding_model(original_loss_kw)
display(base.impedance_matrix_ohm)
display(base.admittance_matrix_s)

changed = winding_model(changed_loss_kw)
r1 = real(base.impedance_matrix_ohm[1, 1])
r2 = real(changed.impedance_matrix_ohm[1, 1])
println((original_ohm=r1, changed_ohm=r2, difference_ohm=r2-r1))
