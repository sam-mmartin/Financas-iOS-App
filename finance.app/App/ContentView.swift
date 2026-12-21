//
//  ContentView.swift
//  finance.app
//
//  Created by Samuel on 01/11/26.
//
import SwiftUI
import SwiftData
import OSLog
import ContratoViagemFinancas

struct ArquivoRecebido: Identifiable {
    let id = UUID()
    let url: URL
}

#if os(iOS)
struct ContentView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var fase
    
    @State private var mes = Mes()
    @State private var mesCorrente = Mes()
    @State private var geracao = GeracaoAoAtivar()
    @State private var arquivoRecebido: ArquivoRecebido?
    
    var body: some View {
        TabView {
            Tab("Resumo", systemImage: "chart.pie") {
                NavigationStack {
                    ResumoView(mes: mes).seletorDeMes($mes)
                }
            }
            Tab("Despesas", systemImage: "arrow.down.circle") {
                NavigationStack {
                    DespesasView(mes: mes).seletorDeMes($mes)
                }
            }
            Tab("Receitas", systemImage: "arrow.up.circle") {
                NavigationStack {
                    ReceitasView(mes: mes).seletorDeMes($mes)
                }
            }
            Tab("Transferências", systemImage: "arrow.left.arrow.right") {
                NavigationStack {
                    TransferenciasView(mes: mes).seletorDeMes($mes)
                }
            }
            Tab("Ajustes", systemImage: "gearshape") {
                NavigationStack {
                    AjustesView()
                }
            }
        }
        .onChange(of: fase, initial: true) { _, nova in
            if nova == .background {
                PainelDaSincronizacao.doApp.antecipar(context)
            }
            
            guard nova == .active else {
                return
            }
            
            ArquivosTemporarios.limparInbox()
            ArquivosTemporarios.limparInbox(pasta: ArquivosTemporarios.pastaRecebidos)
            
            let agora = Mes()
            mes = Mes.aoVoltar(exibido: mes,
                               correnteAntes: mesCorrente,
                               correnteAgora: agora)
            mesCorrente = agora
            
            Sincronizador.compartilhado.agendar(contexto: context)
            
            Task {
                // Antes de gerar: o Mac pode já ter gerado o mês, e você pode ter
                // excluído lá um desses lançamentos. Gerar primeiro o traria de volta.
                await PainelDaSincronizacao.doApp.automatica(context)
                gerarRecorrentes(em: agora)
            }
        }
        .aoGravarOBanco {
            Sincronizador.compartilhado.agendar(contexto: context)
            PainelDaSincronizacao.doApp.agendar(context)
        }
        .onOpenURL { url in
            guard url.isFileURL,
                  url.pathExtension.lowercased() == PacoteDespesasViagem.extensaoDoArquivo else {
                return
            }
            
            let recebido: URL
            do {
                recebido = try ArquivosTemporarios.guardarRecebido(url)
            } catch {
                // Sem mover, segue com a cópia da Inbox, como antes.
                Logger.dados.error("Não deu para guardar o arquivo recebido: \(error, privacy: .public)")
                recebido = url
            }
            
            arquivoRecebido = ArquivoRecebido(url: recebido)
        }
        .sheet(item: $arquivoRecebido) { arquivo in
            ImportarViagemView(url: arquivo.url, apagarArquivo: true)
        }
    }
    
    /// Só na primeira ativação e na virada do mês: formulário e importação já geram
    /// por conta própria. Se a geração falhar, o erro vai para o log e o mês não é
    /// marcado como gerado (`geracao.registrar` não roda), então a próxima ativação
    /// tenta de novo.
    private func gerarRecorrentes(em mes: Mes) {
        guard geracao.precisaGerar(em: mes) else {
            return
        }
        
        do {
            _ = try GeracaoRecorrente.gerarPendentes(em: context)
            geracao.registrar(mes)
        } catch {
            Logger.recorrencias.error("Geração ao abrir o app falhou: \(error, privacy: .public)")
        }
    }
}
#endif
