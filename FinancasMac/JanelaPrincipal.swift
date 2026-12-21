//
//  JanelaPrincipal.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import AppKit
import Combine
import OSLog
import SwiftData
import SwiftUI

struct JanelaPrincipal: View {
    @Bindable var estado: EstadoDaJanela
    
    @Environment(\.modelContext) private var context
    
    @State private var mesCorrente = Mes()
    @State private var geracao = GeracaoAoAtivar()
    
    private static let intervalo: Duration = .seconds(300)
    
    private let painel = PainelDaSincronizacao.doApp
    
    var body: some View {
        NavigationSplitView {
            List(selection: $estado.tela) {
                Section("Mês") {
                    itens(Tela.doMes)
                }
                
                Section("Cadastros") {
                    itens(Tela.cadastros)
                }
                
                Section("App") {
                    itens(Tela.doApp)
                }
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 220)
        } detail: {
            NavigationStack {
                conteudo
            }
            .id(estado.tela)
        }
        .sheet(item: $estado.novo) { novo in
            formulario(novo)
        }
        .alert("Não foi possível sincronizar",
               isPresented: Binding(get: { estado.erro != nil },
                                    set: { if !$0 { estado.erro = nil } }),
               presenting: estado.erro) { _ in
            Button("OK") {}
        } message: { erro in
            Text(erro)
        }
        .task {
            await ativar()
            
            // O app do Mac pode ficar aberto o dia todo: sem isto, o que foi lançado
            // no iPhone só apareceria ao voltar para a janela.
            while (try? await Task.sleep(for: Self.intervalo)) != nil {
                await painel.automatica(context)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task {
                await ativar()
            }
        }
        .aoGravarOBanco {
            painel.agendar(context)
        }
    }
    
    private func itens(_ telas: [Tela]) -> some View {
        ForEach(telas) { tela in
            Label(tela.titulo, systemImage: tela.icone)
                .badge(tela == .sincronizacao && painel.erro != nil ? 1 : 0)
                .tag(tela)
        }
    }
    
    @ViewBuilder
    private func formulario(_ novo: NovoLancamento) -> some View {
        switch novo {
        case .despesa:
            DespesaFormView(dataInicial: estado.mes.dataSugerida())
        case .receita:
            ReceitaFormView(dataInicial: estado.mes.dataSugerida())
        case .transferencia:
            // Num mês futuro, a data sugerida seria futura: fica hoje.
            TransferenciaFormView(dataInicial: min(estado.mes.dataSugerida(), .now))
        }
    }
    
    @ViewBuilder
    private var conteudo: some View {
        switch estado.tela {
        case .resumo:
            ResumoView(mes: estado.mes).seletorDeMes($estado.mes)
        case .despesas:
            DespesasView(mes: estado.mes).seletorDeMes($estado.mes)
        case .receitas:
            ReceitasView(mes: estado.mes).seletorDeMes($estado.mes)
        case .transferencias:
            TransferenciasView(mes: estado.mes).seletorDeMes($estado.mes)
        case .contas:
            ContasView()
        case .categorias:
            CategoriasView()
        case .recorrentes:
            RecorrenciasView()
        case .mapa:
            MapaDespesasView()
        case .sincronizacao:
            SincronizacaoView()
        case .dados:
            DadosView()
        case nil:
            ContentUnavailableView("Escolha um item na barra lateral", systemImage: "sidebar.left")
        }
    }
    
    /// Ao abrir o app e ao voltar para ele.
    private func ativar() async {
        let agora = Mes()
        estado.mes = Mes.aoVoltar(exibido: estado.mes,
                                  correnteAntes: mesCorrente,
                                  correnteAgora: agora)
        mesCorrente = agora
        
        // Antes de gerar: o iPhone pode já ter gerado o mês, e você pode ter excluído
        // lá um desses lançamentos. Gerar primeiro o traria de volta.
        await painel.automatica(context)
        
        guard geracao.precisaGerar(em: agora) else {
            return
        }
        
        do {
            _ = try GeracaoRecorrente.gerarPendentes(em: context)
            geracao.registrar(agora)
        } catch {
            Logger.recorrencias.error("Geração ao abrir o app falhou: \(error, privacy: .public)")
        }
    }
}

#Preview(traits: .dadosExemplo) {
    JanelaPrincipal(estado: EstadoDaJanela())
}
