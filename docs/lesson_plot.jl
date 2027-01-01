using Printf
const colors = ["#006e74", "#b54917", "#4955ac"]

function chart(file, x, series, labels, xlabel, ylabel, ticks, title)
    left, right = extrema(x)
    X(t) = round(86 + 684*(t-left)/(right-left), digits=2)
    Y(v) = round(310 - 224*(v-first(ticks))/(last(ticks)-first(ticks)), digits=2)
    open(file, "w") do io
        println(io, """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 382" width="800" height="382">
        <title>$title</title><rect width="800" height="382" fill="#fff"/>
        <g fill="#203849" font-family="Arial, sans-serif" font-size="17">
        <text x="86" y="60" font-weight="bold">$ylabel</text>
        <text x="428" y="370" text-anchor="middle">$xlabel</text>""")
        for t in range(left, right, length=6)
            value = @sprintf("%.3g",t)
            abs(parse(Float64,value)-t) > 0.001*(right-left) && (value = @sprintf("%.4g",t))
            println(io, """<path stroke="#dce5eb" d="M$(X(t)) 86V310"/><text x="$(X(t))" y="338" text-anchor="middle">$value</text>""")
        end
        for v in ticks
            value = @sprintf("%.4g", v)
            println(io, """<path stroke="#dce5eb" d="M86 $(Y(v))H770"/><text x="73" y="$(Y(v)+6)" text-anchor="end">$value</text>""")
        end
        println(io, """<path stroke="#5f7586" d="M86 86V310H770" fill="none"/>""")
        for (i,s) in enumerate(series)
            color = colors[i]
            key = 86 + (i-1)*222
            data = join(("$(X(t)),$(Y(v))" for (t,v) in zip(x,s)), " ")
            @assert all(v -> first(ticks)-1e-8 <= v <= last(ticks)+1e-8, s)
            println(io, """<path stroke="$color" stroke-width="3" d="M$key 24h28"/><text x="$(key+36)" y="30">$(labels[i])</text>
            <polyline stroke="$color" stroke-width="$(length(x) > 1500 ? 1.6 : 2.8)" stroke-linejoin="round" fill="none" points="$data"/>""")
            if length(x) <= 10
                for (t,v) in zip(x,s)
                    println(io, """<circle cx="$(X(t))" cy="$(Y(v))" r="5" fill="$color" stroke="white"/>""")
                end
            end
        end
        println(io, "</g></svg>")
    end
end
