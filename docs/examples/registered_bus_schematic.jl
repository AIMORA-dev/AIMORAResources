# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
# Structural symbol/layout example only; no numerical study is executed or qualified.
using AIMORAProject, AIMORALayout
import AIMORACatalogs
using SHA

function studio_model()
    graph_example = Base.include(Module(gensym(:TypedGraphExample)),
        joinpath(pkgdir(AIMORAProject), "examples", "semantic_graphs.jl"))
    asset_example = Base.include(Module(gensym(:CanonicalAssetExample)),
        joinpath(pkgdir(AIMORAProject), "examples", "canonical_assets.jl"))
    base = graph_example.project
    source_asset = asset_example.asset
    provenance = source_asset.provenance
    catalog_path = joinpath(pkgdir(AIMORACatalogs), "equipment", "system.toml")
    catalog = CatalogBinding(
        ProjectReference(ReferenceCatalog,
            GlobalId("aimora://catalog/system/power.busbar@1.0.0")),
        v"1.0.0", ContentDigest(bytes2hex(SHA.sha256(read(catalog_path)))), provenance,
    )
    asset = CanonicalAsset(source_asset.identity, source_asset.asset_type,
        collect(source_asset.common), collect(source_asset.realizations), provenance;
        catalog = catalog)
    document_id = ProjectId("drawing.document.registered_bus")
    view_id = ProjectId("drawing.view.registered_bus")
    layer_id = ProjectId("drawing.layer.registered_bus")
    document = DrawingDocument(ObjectIdentity(document_id), "Registered bus schematic",
        [view_id], ProjectId[], provenance)
    view = DrawingView(ObjectIdentity(view_id), document_id, "Model", DrawingModelSpace,
        provenance; semantic_view = asset.identity.id)
    layer = DrawingLayer(ObjectIdentity(layer_id), document_id, "Equipment", provenance)
    drawings = DrawingWorkspace(documents = [document], views = [view], layers = [layer])
    project = CanonicalProject(base.metadata, base.registry, base.units,
        collect(base.records), base.graphs, AssetLibrary(assets = [asset]), base.hierarchy,
        base.control_system, base.event_scenarios, base.orchestration, drawings)
    validate_project(project)
    return (project = project, request = LayoutRequest(view_id, layer_id, provenance))
end
