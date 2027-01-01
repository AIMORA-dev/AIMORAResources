original_loss_kw = 420.0
changed_loss_kw = 500.0

using AIMORA
using AIMORA.TransformerParameters
println((julia_version=VERSION, aimora_version=pkgversion(AIMORA)))

function winding_model(loss_kw)
    test = TransformerShortCircuitCase(
        1, [132.0, 33.0], [Float64(loss_kw)], [10.5], [100.0],
        0.8, 100.0, [(:H1, :H0), (:X1, :X0)])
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
