module IECShortCircuitReference

using LinearAlgebra

export independent_iec_radial_analytical,
       independent_iec_dense_sequence_solve,
       independent_iec_fortescue_fault

const _ALPHA = cis(2.0 * pi / 3.0)
const _ALPHA2 = cis(-2.0 * pi / 3.0)

"""
    independent_iec_radial_analytical(; u_hv_kv, u_lv_kv, sk_mva, rx_grid, sn_tx_mva, ukr_pct, urr_pct, r_line_ohm, x_line_ohm, r0_line_ohm, x0_line_ohm, c_lv, c_hv, freq_hz, t_min_s, t_k_s, vector_group=:Dyn, zn_lv_ohm=0.0+0.0im, apply_kt=true, temp_c=20.0)

Independent closed-form analytical IEC 60909-0:2016 calculation for an external
grid -> two-winding transformer -> radial LV/MV cable feeder, computing exact
Thevenin impedances in ohms at the LV feeder end, `I_k''` (3ph, SLG, LL, LLG),
`kappa`, `i_p`, `i_dc`, `I_th`, and `I^2 t`. Shares zero code with production
solver kernels.
"""
function independent_iec_radial_analytical(;
    u_hv_kv::Real,
    u_lv_kv::Real,
    sk_mva::Real,
    rx_grid::Real,
    sn_tx_mva::Real,
    ukr_pct::Real,
    urr_pct::Real,
    r_line_ohm::Real,
    x_line_ohm::Real,
    r0_line_ohm::Real,
    x0_line_ohm::Real,
    c_lv::Real,
    c_hv::Real,
    c_max_lv::Real = 1.10,
    freq_hz::Real = 50.0,
    t_min_s::Real = 0.10,
    t_k_s::Real = 1.0,
    vector_group::Symbol = :Dyn,
    zn_lv_ohm::Number = 0.0 + 0.0im,
    apply_kt::Bool = true,
    temp_c::Real = 20.0,
    alpha_temp::Real = 0.004,
)
    # 1. External grid impedance referred to LV side
    z_q_hv = (c_hv * u_hv_kv^2) / sk_mva
    x_q_hv = z_q_hv / sqrt(1.0 + rx_grid^2)
    r_q_hv = rx_grid * x_q_hv
    t_ratio = u_hv_kv / u_lv_kv
    z_q_lv = ComplexF64(r_q_hv, x_q_hv) / (t_ratio^2)

    # 2. Transformer impedance on LV side with exact IEC 60909-0:2016 Eq. (12a) K_T
    z_tx_pu = ukr_pct / 100.0
    r_tx_pu = urr_pct / 100.0
    x_tx_pu = sqrt(max(0.0, z_tx_pu^2 - r_tx_pu^2))
    kt = apply_kt ? (0.95 * c_max_lv / (1.0 + 0.6 * x_tx_pu)) : 1.0
    z_tx_lv = kt * ComplexF64(r_tx_pu, x_tx_pu) * (u_lv_kv^2 / sn_tx_mva)

    # 3. Cable impedance at operating temperature
    ftemp = 1.0 + alpha_temp * (temp_c - 20.0)
    z1_line = ComplexF64(ftemp * r_line_ohm, x_line_ohm)
    z0_line = ComplexF64(ftemp * r0_line_ohm, x0_line_ohm)

    z1_tot = z_q_lv + z_tx_lv + z1_line
    z2_tot = z1_tot
    z0_tot = if vector_group == :Dyn
        z_tx_lv + 3.0 * ComplexF64(zn_lv_ohm) + z0_line
    elseif vector_group == :YNyn
        z_q_lv + z_tx_lv + 3.0 * ComplexF64(zn_lv_ohm) + z0_line
    else
        ComplexF64(Inf, Inf)
    end

    # Equivalent voltage source at faulted LV bus (kV line-to-neutral)
    e_ln_kv = c_lv * u_lv_kv / sqrt(3.0)
    ik3_ka = abs(e_ln_kv / z1_tot)
    ik2_ka = sqrt(3.0) * abs(e_ln_kv / (z1_tot + z2_tot))
    ik1_ka = isfinite(real(z0_tot)) ? 3.0 * abs(e_ln_kv / (z1_tot + z2_tot + z0_tot)) : 0.0

    # LLG fault current on phases B-C
    i0_llg, i1_llg, i2_llg = if isfinite(real(z0_tot))
        zp = (z2_tot * z0_tot) / (z2_tot + z0_tot)
        i1 = e_ln_kv / (z1_tot + zp)
        i2 = -i1 * (z0_tot / (z2_tot + z0_tot))
        i0 = -i1 * (z2_tot / (z2_tot + z0_tot))
        (i0, i1, i2)
    else
        i1 = e_ln_kv / (z1_tot + z2_tot)
        (0.0 + 0.0im, i1, -i1)
    end
    ib_llg = i0_llg + _ALPHA2 * i1_llg + _ALPHA * i2_llg
    ic_llg = i0_llg + _ALPHA * i1_llg + _ALPHA2 * i2_llg
    ik2e_ka = max(abs(ib_llg), abs(ic_llg))
    ignd_llg_ka = 3.0 * abs(i0_llg)

    # Radial network Method C == Method B (series impedance scales identically with fc)
    rx = real(z1_tot) / imag(z1_tot)
    kappa = 1.02 + 0.98 * exp(-3.0 * rx)
    ip3_ka = kappa * sqrt(2.0) * ik3_ka
    idc3_ka = sqrt(2.0) * ik3_ka * exp(-2.0 * pi * freq_hz * t_min_s * rx)
    ln_km1 = log(kappa - 1.0)
    m_th = (exp(4.0 * freq_hz * t_k_s * ln_km1) - 1.0) / (2.0 * freq_hz * t_k_s * ln_km1)
    ith3_ka = ik3_ka * sqrt(m_th + 1.0)
    i2t3_ka2s = ith3_ka^2 * t_k_s

    return (
        kt = kt,
        z1_ohm = z1_tot,
        z2_ohm = z2_tot,
        z0_ohm = z0_tot,
        ik3_ka = ik3_ka,
        ik1_ka = ik1_ka,
        ik2_ka = ik2_ka,
        ik2e_ka = ik2e_ka,
        ignd_llg_ka = ignd_llg_ka,
        rx = rx,
        kappa = kappa,
        ip3_ka = ip3_ka,
        idc3_ka = idc3_ka,
        ith3_ka = ith3_ka,
        i2t3_ka2s = i2t3_ka2s,
    )
end

"""
    independent_iec_fortescue_fault(z1, z2, z0, e_ln_kv, fault_type; zf=0.0+0.0im, zg=0.0+0.0im)

Independent symmetrical-component Fortescue boundary equations returning exact
sequence currents `(I0, I1, I2)`, phase currents `(Ia, Ib, Ic)`, and fault-bus
phase voltages `(Va, Vb, Vc)`.
"""
function independent_iec_fortescue_fault(
    z1::ComplexF64,
    z2::ComplexF64,
    z0::ComplexF64,
    e_ln_kv::ComplexF64,
    fault_type::Symbol;
    zf::ComplexF64 = 0.0 + 0.0im,
    zg::ComplexF64 = 0.0 + 0.0im,
)
    i0 = 0.0 + 0.0im; i1 = 0.0 + 0.0im; i2 = 0.0 + 0.0im
    if fault_type == :three_phase
        i1 = e_ln_kv / (z1 + zf)
    elseif fault_type == :ll
        i1 = e_ln_kv / (z1 + z2 + zf)
        i2 = -i1
    elseif fault_type == :slg
        if isfinite(real(z0))
            i1 = e_ln_kv / (z1 + z2 + z0 + 3.0 * zf)
            i2 = i1; i0 = i1
        end
    elseif fault_type == :llg
        if isfinite(real(z0))
            z2e = z2 + zf
            z0e = z0 + zf + 3.0 * zg
            i1 = e_ln_kv / (z1 + zf + (z2e * z0e) / (z2e + z0e))
            i2 = -i1 * z0e / (z2e + z0e)
            i0 = -i1 * z2e / (z2e + z0e)
        else
            i1 = e_ln_kv / (z1 + z2 + 2.0 * zf)
            i2 = -i1
        end
    else
        throw(ArgumentError("unsupported fault_type: $fault_type"))
    end
    A = ComplexF64[
        1.0 1.0 1.0;
        1.0 _ALPHA2 _ALPHA;
        1.0 _ALPHA _ALPHA2
    ]
    i_abc = A * ComplexF64[i0, i1, i2]
    v_seq = ComplexF64[
        isfinite(real(z0)) ? (-z0 * i0) : 0.0im,
        e_ln_kv - z1 * i1,
        -z2 * i2,
    ]
    v_abc = A * v_seq
    return (
        i_seq = (i0, i1, i2),
        i_abc = (i_abc[1], i_abc[2], i_abc[3]),
        v_seq = (v_seq[1], v_seq[2], v_seq[3]),
        v_abc = (v_abc[1], v_abc[2], v_abc[3]),
    )
end

"""
    independent_iec_dense_sequence_solve(Y1, Y2, Y0, Yc, fault_idx, c_k, i_base_k; conv_injections=Tuple{Int, ComplexF64}[])

Independent dense matrix inversion (`inv(Matrix(Y))`) reference for meshed
multi-source IEC 60909-0:2016 networks with optional converter current-source
superposition and Method C equivalent-frequency `kappa`.
"""
function independent_iec_dense_sequence_solve(
    Y1::AbstractMatrix{ComplexF64},
    Y2::AbstractMatrix{ComplexF64},
    Y0::AbstractMatrix{ComplexF64},
    Yc::AbstractMatrix{ComplexF64},
    fault_idx::Int,
    c_k::Float64,
    i_base_k::Float64;
    conv_injections::AbstractVector{Tuple{Int, ComplexF64}} = Tuple{Int, ComplexF64}[],
    zf_pu::ComplexF64 = 0.0 + 0.0im,
)
    Z1 = inv(Matrix{ComplexF64}(Y1))
    Z2 = inv(Matrix{ComplexF64}(Y2))
    Z0 = inv(Matrix{ComplexF64}(Y0))
    Zc = inv(Matrix{ComplexF64}(Yc))

    z1_kk = Z1[fault_idx, fault_idx]
    z2_kk = Z2[fault_idx, fault_idx]
    z0_kk = Z0[fault_idx, fault_idx]
    zc_kk = Zc[fault_idx, fault_idx]

    i1_net = c_k / (z1_kk + zf_pu)
    i1_pf = 0.0 + 0.0im
    for (cj, ipf) in conv_injections
        i1_pf += (Z1[fault_idx, cj] / (z1_kk + zf_pu)) * ipf
    end
    i1_tot = i1_net + i1_pf
    rx_c = 0.4 * real(zc_kk) / imag(zc_kk)
    kappa_c = 1.02 + 0.98 * exp(-3.0 * rx_c)
    ip_ka = (kappa_c * sqrt(2.0) * abs(i1_net) + sqrt(2.0) * abs(i1_pf)) * i_base_k
    return (
        z1_kk = z1_kk,
        z2_kk = z2_kk,
        z0_kk = z0_kk,
        ik3_ka = abs(i1_tot) * i_base_k,
        ik3_net_ka = abs(i1_net) * i_base_k,
        ik3_pf_ka = abs(i1_pf) * i_base_k,
        rx_c = rx_c,
        kappa_c = kappa_c,
        ip_ka = ip_ka,
    )
end

end
