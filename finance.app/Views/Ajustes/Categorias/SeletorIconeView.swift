//
//  SeletorIconeView.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import SwiftUI

struct SeletorIconeView: View {
    @Binding var selecionado: String
    
    @Environment(\.dismiss) private var dismiss
    @State private var busca = ""
    @State private var outro = ""
    
    private let colunas = [
        GridItem(.adaptive(minimum: 52),
                 spacing: 12)
    ]
    
    private var nomeOutro: String {
        outro.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if let termo = Busca.termo(busca) {
                        let resultados = CatalogoIcones.buscar(termo)
                        
                        if resultados.isEmpty {
                            ContentUnavailableView.search(text: termo)
                        } else {
                            grade(resultados)
                        }
                    } else {
                        ForEach(CatalogoIcones.grupos) { grupo in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(grupo.nome)
                                    .font(.headline)
                                grade(grupo.icones)
                            }
                        }
                    }
                    
                    outroSimbolo
                }
                .padding()
            }
            .searchable(text: $busca,
                        prompt: "Buscar (ex.: casa, remédio, gasolina)")
            .navigationTitle("Ícone")
            .tamanhoDaFolha()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }
    
    private func grade(_ icones: [CatalogoIcones.Icone]) -> some View {
        LazyVGrid(columns: colunas, spacing: 12) {
            ForEach(icones) { icone in
                Button {
                    escolher(icone.simbolo)
                } label: {
                    Image(systemName: icone.simbolo)
                        .font(.title2)
                        .frame(width: 52, height: 52)
                        .background(selecionado == icone.simbolo
                                    ? Color.accentColor.opacity(0.25)
                                    : Color.secondary.opacity(0.1),
                                    in: .rect(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(icone.palavras.first ?? icone.simbolo)
                .accessibilityAddTraits(selecionado == icone.simbolo
                                        ? .isSelected
                                        : [])
            }
        }
    }
    
    private var outroSimbolo: some View {
        let nome = nomeOutro
        let valido = SimboloSF.existe(nome)
        
        return VStack(alignment: .leading, spacing: 8) {
            Text("Outro símbolo")
                .font(.headline)
            
            HStack(spacing: 12) {
                Image(systemName: valido
                      ? nomeOutro
                      : "questionmark.square.dashed")
                .font(.title2)
                .frame(width: 52, height: 52)
                .foregroundStyle(valido ? .primary : .secondary)
                
                TextField("Nome do SF Symbol (ex.: cart.fill)", text: $outro)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                
                Button("Usar") {
                    escolher(nome)
                }
                .disabled(!valido)
            }
            
            Text("Qualquer símbolo do app SF Symbols, gratuito para Mac, serve aqui.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
    
    private func escolher(_ simbolo: String) {
        selecionado = simbolo
        dismiss()
    }
}

#Preview {
    SeletorIconeView(selecionado: .constant("house"))
}
