//
//  AjustesView.swift
//  finance.app
//
//  Created by Samuel on 03/11/26.
//
import SwiftUI

struct AjustesView: View {
    var body: some View {
        List {
            NavigationLink {
                ContasView()
            } label: {
                Label("Contas", systemImage: "building.columns")
            }
            
            NavigationLink {
                CategoriasView()
            } label: {
                Label("Categorias", systemImage: "tag")
            }
            
            NavigationLink {
                RecorrenciasView()
            } label: {
                Label("Despesas recorrentes", systemImage: "arrow.triangle.2.circlepath")
            }
            
            NavigationLink {
                MapaDespesasView()
            } label: {
                Label("Mapa das despesas", systemImage: "map")
            }
            
            NavigationLink {
                SincronizacaoView()
            } label: {
                Label("Sincronização", systemImage: "arrow.trianglehead.2.clockwise.rotate.90.icloud")
            }
            .badge(PainelDaSincronizacao.doApp.erro == nil ? 0 : 1)
            
            NavigationLink {
                DadosView()
            } label: {
                Label("Dados", systemImage: "externaldrive")
            }
        }
        .navigationTitle("Ajustes")
    }
}
