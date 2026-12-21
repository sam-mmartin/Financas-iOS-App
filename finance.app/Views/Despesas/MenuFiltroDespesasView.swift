//
//  MenuFiltroDespesasView.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import SwiftUI
import SwiftData

struct MenuFiltroDespesasView: View {
    @Binding var filtro: FiltroDespesas
    @Query(sort: \Categoria.nome) private var categorias: [Categoria]
    
    var body: some View {
        Menu {
            Picker("Status", selection: $filtro.status) {
                ForEach(FiltroDespesas.Status.allCases) {
                    Text($0.nome).tag($0)
                }
            }
            .pickerStyle(.menu)
            
            Picker("Forma de pagamento", selection: $filtro.forma) {
                Text("Todas").tag(FormaPagamento?.none)
                ForEach(FormaPagamento.allCases) {
                    Label($0).tag(Optional($0))
                }
            }
            .pickerStyle(.menu)
            
            if !categorias.isEmpty {
                Picker("Categoria", selection: $filtro.categoria) {
                    Text("Todas").tag(FiltroDespesas.FiltroCategoria.todas)
                    Text("Sem categoria").tag(FiltroDespesas.FiltroCategoria.semCategoria)
                    
                    ForEach(categorias) { categoria in
                        Label(categoria.nome, simbolo: categoria.icone)
                            .tag(FiltroDespesas.FiltroCategoria.categoria(categoria.persistentModelID))
                    }
                }
                .pickerStyle(.menu)
            }
            
            if filtro.temFiltros {
                Button("Limpar filtros", systemImage: "xmark.circle") {
                    filtro.limparFiltros()
                }
            }
        } label: {
            Label("Filtros", systemImage: "line.3.horizontal.decrease")
                .symbolVariant(filtro.temFiltros ? .circle.fill : .circle)
        }
        .accessibilityValue(filtro.temFiltros ? "Ativos" : "Nenhum")
        .onChange(of: categorias.map(\.persistentModelID), initial: true) { _, existentes in
            filtro.conferirCategoria(existentes: Set(existentes))
        }
    }
}
