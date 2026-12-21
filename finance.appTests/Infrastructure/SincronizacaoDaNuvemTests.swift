//
//  SincronizacaoDaNuvemTests.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

/// O arquivo da nuvem na memória, com as mesmas regras de revisão do Dropbox.
@MainActor
final class NuvemDeTeste: ArquivoNaNuvem {
    private(set) var versao: VersaoNaNuvem?
    private(set) var envios = 0
    private var revisoes = 0
    
    /// Rodam no meio da rede: é onde o outro aparelho, ou a pessoa, pode mexer.
    var aoBaixar: (@MainActor () throws -> Void)?
    var aoEnviar: (@MainActor () async throws -> Void)?
    
    @MainActor
    func baixar() async throws -> VersaoNaNuvem? {
        let baixada = versao
        await Task.yield()
        try aoBaixar?()
        
        return baixada
    }
    
    @MainActor
    func enviar(_ dados: Data, sobre revisao: String?) async throws {
        try await aoEnviar?()
        
        guard revisao == versao?.revisao else {
            throw ErroDropbox.mudouNaNuvem
        }
        
        envios += 1
        revisoes += 1
        versao = VersaoNaNuvem(dados: dados, revisao: "r\(revisoes)")
    }
    
    func apagar() {
        versao = nil
    }
}

@MainActor
@Suite final class SincronizacaoDaNuvemTests {
    /// Um aparelho inteiro: banco, base, cópias de segurança e código.
    @MainActor
    final class Aparelho {
        let container: ModelContainer
        let copias: CopiasDeSeguranca
        let base: BaseDaSincronizacao
        let sincronizacao: SincronizacaoDaNuvem
        
        init(nuvem: NuvemDeTeste, pasta: URL, chave: ChaveDeSincronizacao?) throws {
            let cofre = CofreDeTeste()
            
            if let chave {
                try cofre.guardar(chave.segredo, em: .chaveDeSincronizacao)
            }
            
            container = try Banco.emMemoria()
            copias = CopiasDeSeguranca(pasta: pasta.appending(path: "copias"))
            base = BaseDaSincronizacao(pasta: pasta)
            sincronizacao = SincronizacaoDaNuvem(arquivo: nuvem, cofre: cofre, base: base, copias: copias)
        }
        
        var contexto: ModelContext { container.mainContext }
        
        @discardableResult
        func sincronizar() async throws -> SincronizacaoDaNuvem.Resultado {
            try await sincronizacao.sincronizar(contexto)
        }
        
        func lancar(_ descricao: String, valor: Decimal = 10) throws {
            contexto.insert(Despesa(descricao: descricao, valor: valor,
                                    data: dia(2026, 12, 5), formaPagamento: .pix))
            try contexto.save()
        }
        
        func excluir(_ descricao: String) throws {
            contexto.delete(try #require(try despesas().first { $0.descricao == descricao }))
            try contexto.save()
        }
        
        func despesas() throws -> [Despesa] {
            try contexto.fetch(FetchDescriptor<Despesa>())
        }
        
        func descricoes() throws -> [String] {
            try despesas().map(\.descricao).sorted()
        }
    }
    
    private let pasta = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    private let nuvem = NuvemDeTeste()
    private let chave = ChaveDeSincronizacao()
    private let iphone: Aparelho
    private let mac: Aparelho
    
    init() throws {
        iphone = try Aparelho(nuvem: nuvem, pasta: pasta.appending(path: "iphone"), chave: chave)
        mac = try Aparelho(nuvem: nuvem, pasta: pasta.appending(path: "mac"), chave: chave)
    }
    
    deinit {
        try? FileManager.default.removeItem(at: pasta)
    }
    
    // MARK: - Ida e volta
    
    @Test func oSegundoAparelhoRecebeTudo() async throws {
        try iphone.lancar("Mercado")
        try iphone.lancar("Aluguel")
        
        let ida = try await iphone.sincronizar()
        let volta = try await mac.sincronizar()
        
        #expect(ida == .init(recebido: nil, enviou: true, conflitos: []))
        #expect(volta == .init(recebido: "2 novos", enviou: false, conflitos: []))
        #expect(try mac.descricoes() == ["Aluguel", "Mercado"])
    }
    
    @Test func semNovidadeNaoEnviaNada() async throws {
        try iphone.lancar("Mercado")
        try await iphone.sincronizar()
        
        let resultado = try await iphone.sincronizar()
        
        #expect(resultado == .init(recebido: nil, enviou: false, conflitos: []))
        #expect(nuvem.envios == 1)
    }
    
    @Test func mudancasDosDoisLadosSeSomam() async throws {
        try iphone.lancar("Mercado")
        try await iphone.sincronizar()
        try await mac.sincronizar()
        
        try iphone.lancar("Do iPhone")
        try mac.lancar("Do Mac")
        try await iphone.sincronizar()
        try await mac.sincronizar()
        try await iphone.sincronizar()
        
        #expect(try iphone.descricoes() == ["Do Mac", "Do iPhone", "Mercado"])
        #expect(try mac.descricoes() == ["Do Mac", "Do iPhone", "Mercado"])
    }
    
    @Test func exclusaoChegaAoOutroAparelho() async throws {
        try iphone.lancar("Mercado")
        try iphone.lancar("Aluguel")
        try await iphone.sincronizar()
        try await mac.sincronizar()
        
        try mac.excluir("Mercado")
        try await mac.sincronizar()
        let resultado = try await iphone.sincronizar()
        
        #expect(resultado.recebido == "1 excluído")
        #expect(try iphone.descricoes() == ["Aluguel"])
    }
    
    // MARK: - No meio da rede
    
    @Test func seANuvemMudarNoMeioTentaDeNovo() async throws {
        try iphone.lancar("Do iPhone")
        try mac.lancar("Do Mac")
        
        // O Mac grava depois que o iPhone baixou e antes de ele enviar.
        nuvem.aoEnviar = { [nuvem, mac] in
            nuvem.aoEnviar = nil
            try await mac.sincronizar()
        }
        let resultado = try await iphone.sincronizar()
        
        #expect(resultado == .init(recebido: "1 novo", enviou: true, conflitos: []))
        #expect(try iphone.descricoes() == ["Do Mac", "Do iPhone"])
        #expect(nuvem.envios == 2)
    }
    
    @Test func lancamentoFeitoDuranteOEnvioVaiNaProxima() async throws {
        try iphone.lancar("Antes")
        nuvem.aoEnviar = { [nuvem, iphone] in
            nuvem.aoEnviar = nil
            try iphone.lancar("Durante")
        }
        
        try await iphone.sincronizar()
        #expect(try iphone.descricoes() == ["Antes", "Durante"])
        
        try await iphone.sincronizar()
        try await mac.sincronizar()
        #expect(try mac.descricoes() == ["Antes", "Durante"])
    }
    
    @Test func lancamentoFeitoDuranteODownloadVaiJunto() async throws {
        try iphone.lancar("Antes")
        nuvem.aoBaixar = { [nuvem, iphone] in
            nuvem.aoBaixar = nil
            try iphone.lancar("Durante")
        }
        
        try await iphone.sincronizar()
        try await mac.sincronizar()
        
        #expect(try mac.descricoes() == ["Antes", "Durante"])
    }
    
    /// Recebeu, mas não conseguiu enviar: nada se perde nem volta do nada.
    @Test func envioQueFalhaContinuaPendente() async throws {
        try iphone.lancar("Fica")
        try iphone.lancar("Sai")
        try await iphone.sincronizar()
        try await mac.sincronizar()
        try mac.lancar("Do Mac")
        try await mac.sincronizar()
        
        try iphone.lancar("Do iPhone")
        try iphone.excluir("Sai")
        nuvem.aoEnviar = { throw URLError(.networkConnectionLost) }
        await #expect(throws: URLError.self) {
            try await self.iphone.sincronizar()
        }
        #expect(try iphone.descricoes() == ["Do Mac", "Do iPhone", "Fica"])
        
        nuvem.aoEnviar = nil
        try await iphone.sincronizar()
        try await mac.sincronizar()
        #expect(try iphone.descricoes() == ["Do Mac", "Do iPhone", "Fica"])
        #expect(try mac.descricoes() == ["Do Mac", "Do iPhone", "Fica"])
    }
    
    /// O envio chegou, mas a resposta se perdeu no caminho.
    @Test func respostaPerdidaNaoDuplica() async throws {
        try iphone.lancar("Mercado")
        nuvem.aoEnviar = { [nuvem, mac, iphone] in
            // O Mac grava a mesma cópia que o iPhone estava enviando.
            nuvem.aoEnviar = nil
            try Backup(de: iphone.contexto).aplicar(em: mac.contexto)
            try await mac.sincronizar()
            throw URLError(.timedOut)
        }
        await #expect(throws: URLError.self) {
            try await self.iphone.sincronizar()
        }
        
        let resultado = try await iphone.sincronizar()
        
        #expect(resultado == .init(recebido: nil, enviou: false, conflitos: []))
        #expect(try iphone.descricoes() == ["Mercado"])
    }
    
    @Test func duasChamadasJuntasViramUma() async throws {
        try iphone.lancar("Mercado")
        
        async let primeira = self.iphone.sincronizar()
        async let segunda = self.iphone.sincronizar()
        let resultados = try await [primeira, segunda]
        
        #expect(resultados[0] == resultados[1])
        #expect(nuvem.envios == 1)
    }
    
    // MARK: - Proteções
    
    @Test func guardaUmaCopiaAntesDeMudarOBanco() async throws {
        try iphone.lancar("Do iPhone")
        try await iphone.sincronizar()
        #expect(iphone.copias.listar().isEmpty)             // nada mudou nele
        
        try mac.lancar("Do Mac")
        try await mac.sincronizar()
        
        let arquivo = try #require(mac.copias.listar().first)
        let copia = try Backup.decodificar(Data(contentsOf: arquivo))
        #expect(copia.despesas.map(\.descricao) == ["Do Mac"])
    }
    
    @Test func bancoRecomecadoRecebeTudoDeVolta() async throws {
        try iphone.lancar("Mercado")
        try await iphone.sincronizar()
        
        // Recomeçou, mas a base antiga ficou: nada pode ser entendido como exclusão.
        try iphone.excluir("Mercado")
        try await iphone.sincronizar()
        
        #expect(try iphone.descricoes() == ["Mercado"])
    }
    
    @Test func arquivoApagadoNaNuvemEhRecriado() async throws {
        try iphone.lancar("Mercado")
        try await iphone.sincronizar()
        nuvem.apagar()
        
        let resultado = try await iphone.sincronizar()
        
        #expect(resultado.enviou)
        #expect(try iphone.descricoes() == ["Mercado"])
        #expect(nuvem.versao != nil)
    }
    
    @Test func codigoErradoNaoMexeEmNada() async throws {
        try iphone.lancar("Mercado")
        try await iphone.sincronizar()
        let antes = nuvem.versao
        let outro = try Aparelho(nuvem: nuvem, pasta: pasta.appending(path: "outro"), chave: ChaveDeSincronizacao())
        try outro.lancar("Outra")
        
        await #expect(throws: ArquivoSincronizado.Erro.codigoErrado) {
            try await outro.sincronizar()
        }
        
        #expect(try outro.descricoes() == ["Outra"])
        #expect(nuvem.versao == antes)
    }
    
    @Test func semCodigoNemComeca() async throws {
        let novo = try Aparelho(nuvem: nuvem, pasta: pasta.appending(path: "novo"), chave: nil)
        
        await #expect(throws: SincronizacaoDaNuvem.Erro.semCodigo) {
            try await novo.sincronizar()
        }
        #expect(nuvem.envios == 0)
    }
    
    @Test func itemInvalidoNaoSaiDoAparelho() async throws {
        try iphone.lancar("")
        
        await #expect(throws: SincronizacaoDaNuvem.Erro.self) {
            try await self.iphone.sincronizar()
        }
        #expect(nuvem.envios == 0)
    }
    
    @Test func recebimentoLimpaODesfazer() async throws {
        try iphone.lancar("Mercado")
        try await iphone.sincronizar()
        try mac.lancar("Do Mac")
        let desfazer = UndoManager()
        mac.contexto.undoManager = desfazer
        try mac.excluir("Do Mac")
        #expect(desfazer.canUndo)
        
        try await mac.sincronizar()
        
        #expect(!desfazer.canUndo)
    }
    
    // MARK: - Recorrências e cópias
    
    /// O Mac gerou o mês, e a pessoa excluiu lá o lançamento: ele não pode voltar
    /// quando o iPhone abrir. Por isso os dois sincronizam antes de gerar.
    @Test func lancamentoExcluidoNoMacNaoVolta() async throws {
        let calendario = calendarioSaoPaulo()
        let janeiro = dia(2027, 1, 2)
        iphone.contexto.insert(Recorrencia(descricao: "Aluguel", valor: 990, formaPagamento: .pix,
                                           diaDoMes: 5, inicio: dia(2026, 12, 5)))
        try GeracaoRecorrente.gerarPendentes(em: iphone.contexto, hoje: dia(2026, 12, 21), calendario: calendario)
        try await iphone.sincronizar()
        try await mac.sincronizar()
        
        try GeracaoRecorrente.gerarPendentes(em: mac.contexto, hoje: janeiro, calendario: calendario)
        #expect(try mac.despesas().count == 2)
        mac.contexto.delete(try #require(try mac.despesas().first { $0.data > janeiro }))
        try mac.contexto.save()
        try await mac.sincronizar()
        
        try await iphone.sincronizar()
        try GeracaoRecorrente.gerarPendentes(em: iphone.contexto, hoje: janeiro, calendario: calendario)
        try await iphone.sincronizar()
        try await mac.sincronizar()
        
        #expect(try iphone.despesas().count == 1)
        #expect(try mac.despesas().count == 1)
    }
    
    @Test func restaurarUmaCopiaChegaAoOutroAparelho() async throws {
        try iphone.lancar("Mercado")
        try iphone.lancar("Aluguel")
        try await iphone.sincronizar()
        try await mac.sincronizar()
        
        // Exclusão por engano no Mac, que chega ao iPhone.
        try mac.excluir("Mercado")
        try await mac.sincronizar()
        try await iphone.sincronizar()
        #expect(try iphone.descricoes() == ["Aluguel"])
        
        let copia = try #require(iphone.sincronizacao.copiasGuardadas().first)
        let mudou = try await iphone.sincronizacao.restaurar(copia, em: iphone.contexto)
        #expect(mudou == "1 novo")
        
        try await iphone.sincronizar()
        try await mac.sincronizar()
        #expect(try iphone.descricoes() == ["Aluguel", "Mercado"])
        #expect(try mac.descricoes() == ["Aluguel", "Mercado"])
    }
    
    /// O primeiro recebimento de um aparelho novo não tem o que guardar.
    @Test func bancoVazioNaoViraCopia() async throws {
        try iphone.lancar("Mercado")
        try await iphone.sincronizar()
        try await mac.sincronizar()
        
        #expect(mac.sincronizacao.copiasGuardadas().isEmpty)
    }
    
    /// Uma cópia de antes da virada do mês não pode levar embora o aluguel do mês novo.
    @Test func restaurarCopiaAntigaMantemOsRecorrentesDoMes() async throws {
        let calendario = calendarioSaoPaulo()
        let janeiro = dia(2027, 1, 2)
        iphone.contexto.insert(Recorrencia(descricao: "Aluguel", valor: 990, formaPagamento: .pix,
                                           diaDoMes: 5, inicio: dia(2026, 12, 5)))
        try GeracaoRecorrente.gerarPendentes(em: iphone.contexto, hoje: dia(2026, 12, 21), calendario: calendario)
        try await iphone.sincronizar()
        try await mac.sincronizar()
        
        // O Mac gera janeiro, e o iPhone guarda uma cópia antes de receber.
        try GeracaoRecorrente.gerarPendentes(em: mac.contexto, hoje: janeiro, calendario: calendario)
        try await mac.sincronizar()
        try await iphone.sincronizar()
        
        let copia = try #require(iphone.sincronizacao.copiasGuardadas().first)
        _ = try await iphone.sincronizacao.restaurar(copia, em: iphone.contexto,
                                                     hoje: janeiro, calendario: calendario)
        try await iphone.sincronizar()
        try await mac.sincronizar()
        
        #expect(try iphone.descricoes() == ["Aluguel", "Aluguel"])
        #expect(try mac.descricoes() == ["Aluguel", "Aluguel"])
    }
    
    @Test func naoRestauraComFormularioAberto() async throws {
        let copias = CopiasDeSeguranca(pasta: pasta.appending(path: "ocupado"))
        try copias.guardar(Backup(de: iphone.contexto))
        try iphone.lancar("Mercado")
        
        let ocupada = SincronizacaoDaNuvem(arquivo: nuvem,
                                           cofre: CofreDeTeste(),
                                           base: BaseDaSincronizacao(pasta: pasta.appending(path: "ocupado")),
                                           copias: copias,
                                           podeGravar: { false })
        let copia = try #require(ocupada.copiasGuardadas().first)
        let contexto = iphone.contexto
        
        await #expect(throws: SincronizacaoDaNuvem.Erro.formularioAberto) {
            _ = try await ocupada.restaurar(copia, em: contexto)
        }
        #expect(try iphone.descricoes() == ["Mercado"])
    }
}
