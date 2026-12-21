//
//  PickerCategoria.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import SwiftUI
import SwiftData

struct PickerCategoria: View {
    @Binding private var categoria: Categoria?
    
    @Query(sort: \Categoria.nome) private var categorias: [Categoria]
    
    init(categoria: Binding<Categoria?>) {
        _categoria = categoria
    }
    
    var body: some View {
        Picker("Categoria", selection: $categoria) {
            Text("Sem categoria").tag(Categoria?.none)
            
            ForEach(categorias) { categoria in
                Label(categoria.nome, simbolo: categoria.icone)
                    .tag(Optional(categoria))
            }
        }
    }
}
