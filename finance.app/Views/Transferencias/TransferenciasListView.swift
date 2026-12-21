//
//  TransferenciasListView.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import SwiftUI
import SwiftData

struct TransferenciasListView: View {
    @Environment(\.modelContext) private var context
    @Query private var transferencias: [Transferencia]
    @Query(sort: [SortDescriptor(\Conta.nome), SortDescriptor(\Conta.tipoRaw)]) private var contas: [Conta]
    
    @State private var emEdicao: Transferencia?
    @State private var aviso: AvisoDesfazer?
    
    init(mes: Mes) {
        _transferencias = Query(filter: Transferencia.doMes(mes),
                                sort: Transferencia.maisRecentesPrimeiro)
    }
    
    var body: some View {
        List {
            ForEach(SecoesPorDia.agrupar(transferencias) { $0.data }) { secao in
                Section(SecoesPorDia.titulo(secao.dia)) {
                    ForEach(secao.itens) { transferencia in
                        linha(transferencia)
                    }
                }
            }
        }
        .overlay {
            if transferencias.isEmpty {
                if contas.count < 2 {
                    ContentUnavailableView("Cadastre duas contas",
                                           systemImage: "building.columns",
                                           description: Text("Para transferir, cadastre pelo menos duas contas na tela Contas."))
                } else {
                    ContentUnavailableView("Nenhuma transferência",
                                           systemImage: "arrow.left.arrow.right",
                                           description: Text("\(Palavra.toque) em + para registrar dinheiro que passou de uma conta para outra."))
                }
            }
        }
        .sheet(item: $emEdicao) {
            TransferenciaFormView(transferencia: $0, aoExcluir: excluir)
        }
        .avisoDesfazer($aviso)
        .onChange(of: aviso) { _, novo in
            if novo == nil {
                context.salvarAgora()      // fim da janela do desfazer: grava a exclusão (ou o que voltou)
            }
        }
    }
    
    private func linha(_ transferencia: Transferencia) -> some View {
        let nomes = TransferenciaRowView.nomes(de: transferencia, em: contas)
        
        return Button {
            emEdicao = transferencia
        } label: {
            TransferenciaRowView(transferencia: transferencia,
                                 origem: nomes.origem,
                                 destino: nomes.destino)
        }
        .foregroundStyle(.primary)
        .linhaClicavel()
        .menuDaLinha {
            Button("Editar...", systemImage: "pencil") {
                emEdicao = transferencia
            }
            
            Divider()
            
            Button("Excluir", systemImage: "trash", role: .destructive) {
                excluir(transferencia)
            }
        }
        .swipeActions(edge: .trailing) {
            Button("Excluir", systemImage: "trash", role: .destructive) {
                excluir(transferencia)
            }
        }
    }
    
    private func excluir(_ transferencia: Transferencia) {
        let contexto = context
        let exclusao = contexto.excluirDesfazivel(transferencia, descricao: "Excluir transferência")
        
        aviso = AvisoDesfazer(mensagem: "Transferência excluída") {
            contexto.desfazer(exclusao)
        }
    }
}
