# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
# This converter accepts exactly one reviewed file. Never execute arbitrary DSS.
using Libdl, SHA

const source_digest = "3556483bb7a4cef9f1d11554d96bd21920cb56d8e97f10080df2f7e7385e916e"
const source_version = "87dc18b00964d7fb5de8f48da40043968f2667b0"
const source_url = "https://raw.githubusercontent.com/lanl-ansi/PowerModelsDistribution.jl/$source_version/test/data/opendss/IEEE13_Assets.dss"
const notice = joinpath(@__DIR__, "IEEE13_Assets.NOTICE.txt")
const capi_version = "DSS C-API Library version DEV revision UNKNOWN based on OpenDSS SVN UNKNOWN [FPC 3.2.2] (64-bit build) MVMULT INCREMENTAL_Y CONTEXT_API PM 20260813170722; License Status: Open"

function verified(path, digest)
    bytes = read(path)
    bytes2hex(sha256(bytes)) == digest || error("Unexpected input bytes in ", basename(path))
    return bytes
end

function check_dss(lib)
    code = ccall(Libdl.dlsym(lib,:Error_Get_Number),Int32,())
    iszero(code) || error("DSS error ", code, " ",
        unsafe_string(ccall(Libdl.dlsym(lib,:Error_Get_Description),Cstring,())))
end

function command(lib, text)
    ccall(Libdl.dlsym(lib,:Text_Set_Command),Cvoid,(Cstring,),text)
    check_dss(lib)
end

# Copy C-owned arrays before releasing the corresponding storage.
function read_array(lib, name, ::Type{T}) where {T}
    ptr = Ref(Ptr{T}(C_NULL))
    dims = zeros(Int32,4)
    try
        ccall(Libdl.dlsym(lib,name),Cvoid,(Ref{Ptr{T}},Ptr{Int32}),ptr,dims)
        check_dss(lib)
        0 < dims[1] <= 1024 && ptr[] != C_NULL || error("Invalid array for ", name)
        items = unsafe_wrap(Vector{T},ptr[],Int(dims[1]))
        return T === Cstring ? unsafe_string.(items) : copy(items)
    finally
        if T === Cstring
            ccall(Libdl.dlsym(lib,:DSS_Dispose_PPAnsiChar),Cvoid,(Ref{Ptr{Cstring}},Int32),ptr,dims[1])
        else
            dispose = T === Int32 ? :DSS_Dispose_PInteger : :DSS_Dispose_PDouble
            ccall(Libdl.dlsym(lib,dispose),Cvoid,(Ref{Ptr{T}},),ptr)
        end
    end
end

function snapshot(lib)
    command(lib,"set controlmode=off tolerance=1e-12 maxiterations=100")
    command(lib,"solve")
    ccall(Libdl.dlsym(lib,:Solution_Get_Converged),UInt16,()) != 0 || error("DSS did not converge")
    result = Dict{String,Dict{String,Any}}()
    for element in read_array(lib,:Circuit_Get_AllElementNames,Cstring)
        id = lowercase(element)
        kind,name = split(id,'.')
        kind in ("regcontrol","capcontrol") && continue
        kind in ("line","transformer","capacitor","vsource","load") || error("Unexpected element ", id)
        ccall(Libdl.dlsym(lib,:Circuit_SetActiveElement),Int32,(Cstring,),element) >= 0 || error(id)
        check_dss(lib)
        nodes = read_array(lib,:CktElement_Get_NodeOrder,Int32)
        buses = read_array(lib,:CktElement_Get_BusNames,Cstring)
        row = Dict{String,Any}("nodes"=>nodes,"buses"=>buses)
        if kind != "load"
            row["y"] = read_array(lib,:CktElement_Get_Yprim,Float64)
            length(buses)==2 && length(row["y"])==2length(nodes)^2 || error("Invalid matrix ", id)
        end
        if kind == "transformer"
            ccall(Libdl.dlsym(lib,:Transformers_Set_Name),Cvoid,(Cstring,),name)
            for winding in 1:2
                ccall(Libdl.dlsym(lib,:Transformers_Set_Wdg),Cvoid,(Int32,),winding)
                tap = ccall(Libdl.dlsym(lib,:Transformers_Get_Tap),Cdouble,())
                check_dss(lib)
                if winding == 1
                    tap == 1 || error("Unexpected primary tap on ", id)
                else
                    row["tap"] = tap
                end
            end
        elseif kind == "capacitor"
            ccall(Libdl.dlsym(lib,:Capacitors_Set_Name),Cvoid,(Cstring,),name)
            check_dss(lib)
            row["state"] = read_array(lib,:Capacitors_Get_States,Int32)
        end
        haskey(result,id) && error("Duplicate element ", id)
        result[id] = row
    end
    length(result)==35 || error("Unexpected element inventory")
    return result
end

function demands(bytes, raw)
    # Retain exact nameplate powers, not the powers at a solved voltage.
    legs = Tuple{String,String,Symbol,Symbol,Float64,Float64,Float64,Int}[]
    for line in eachline(IOBuffer(bytes))
        startswith(line,"New Load.") || continue
        _,id,fields... = split(line)
        key = lowercase(id)
        props = Dict(split(s,'=') |> Tuple for s in fields)
        row = raw[key]
        bus = first(split(only(row["buses"]),'.'))
        count = parse(Int,props["Phases"])
        wires = [(:earth,:A,:B,:C)[k+1] for k in row["nodes"]]
        count == 3 && push!(wires,first(wires))
        length(wires) == count+1 || error(key)
        for i in 1:count
            push!(legs,(key,bus,wires[i],wires[i+1],parse(Float64,props["kW"])/count,
                parse(Float64,props["kvar"])/count,1000parse(Float64,props["kV"]),parse(Int,props["Model"])))
        end
    end
    length(legs)==17 || error("Unexpected demand inventory")
    return legs
end

function fixed_inputs(file,library)
    bytes = verified(file,source_digest)
    verified(library,"b519c7f6e60585f5c0f18c7b03a168cbefdb433b63e8562a1b1f2b56347ff6d9")
    klu = joinpath(dirname(library),"libklusolvex.so")
    verified(klu,"39b5efc90a7be232b817690a82139cbafc3733c76244f19a151de3c29c6b0639")
    Libdl.dlopen(klu)
    lib = Libdl.dlopen(library)
    ccall(Libdl.dlsym(lib,:DSS_Start),UInt16,(Int32,),0) != 0 || error("DSS unavailable")
    for flag in (:DSS_Set_AllowChangeDir,:DSS_Set_AllowEditor,:DSS_Set_AllowForms,:DSS_Set_AllowDOScmd)
        ccall(Libdl.dlsym(lib,flag),Cvoid,(UInt16,),0)
    end
    version = strip(unsafe_string(ccall(Libdl.dlsym(lib,:DSS_Get_Version),Cstring,())))
    version == capi_version || error("Unexpected DSS version ",version)
    mktempdir() do directory
        cd(directory) do
            write("feeder.dss",bytes)
            command(lib,"redirect feeder.dss")
            fixed = snapshot(lib)
            for (i,tap) in enumerate((1.025,1.05,1.03125))
                command(lib,"edit transformer.reg$i taps=[1.0 $tap]")
            end
            command(lib,"edit capacitor.cap1 states=[0]")
            command(lib,"edit capacitor.cap2 states=[1]")
            changed = snapshot(lib)
            return fixed,changed,demands(bytes,fixed)
        end
    end
end
