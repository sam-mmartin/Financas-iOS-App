//
//  PainelDaSincronizacaoTests.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite final class PainelDaSincronizacaoTests {
    private let pasta = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    private let nomeDasPreferencias = "teste-\(UUID().uuidString)"
    private let preferencias: UserDefaults
    private let arquivo = NuvemDeTeste()
    private let cofre = CofreDeTeste()
    private let formularios = FormulariosAbertos()
    private let container: ModelContainer
    private let nuvem: SincronizacaoDaNuvem
    private let painel: PainelDaSincronizacao
    
    init() throws {
        let formularios = formularios
        preferencias = try #require(UserDefaults(suiteName: nomeDasPreferencias))
        container = try Banco.emMemoria()
        try cofre.guardar(Data("renova".utf8), em: .acessoDropbox)
        nuvem = SincronizacaoDaNuvem(arquivo: arquivo,
                                     cofre: cofre,
                                     base: BaseDaSincronizacao(pasta: pasta),
                                     copias: CopiasDeSeguranca(pasta: pasta.appending(path: "copias")),
                                     podeGravar: { !formularios.algum })
        painel = PainelDaSincronizacao(nuvem: nuvem,
                                       conta: ContaDropbox(cofre: cofre, enviar: { _ in throw URLError(.notConnectedToInternet) }),
                                       preferencias: preferencias)
    }
    
    deinit {
        try? FileManager.default.removeItem(at: pasta)
        UserDefaults.standard.removePersistentDomain(forName: nomeDasPreferencias)
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    private func lancar(_ descricao: String) throws {
        contexto.insert(Despesa(descricao: descricao, valor: 10, data: dia(2026, 12, 5), formaPagamento: .pix))
        try contexto.save()
    }
    
    /// O outro aparelho grava este arquivo na nuvem.
    private func gravarNaNuvem(_ copia: Backup, com chave: ChaveDeSincronizacao) async throws {
        try await arquivo.enviar(ArquivoSincronizado.cifrar(copia, com: chave), sobre: arquivo.versao?.revisao)
    }
    
    private func despesa(_ descricao: String) -> Backup {
        Backup(geradaEm: dia(2026, 12, 1),
               despesas: [.init(id: UUID(), descricao: descricao, valor: ValorSalvo(10),
                                data: dia(2026, 12, 5), formaPagamento: "pix")])
    }
    
    private func esperar(_ condicao: () -> Bool) async throws {
        for _ in 0..<500 where !condicao() {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(condicao())
    }
    
    // MARK: - Código
    
    @Test func criarCodigoEnviaNaPrimeiraSincronizacao() async throws {
        try lancar("Mercado")
        await painel.conferir()
        #expect(painel.conectada == true)
        #expect(painel.codigo == nil)
        
        try await painel.criarCodigo()
        try await painel.sincronizar(contexto)
        
        let codigo = try #require(painel.codigo)
        let chave = try #require(ChaveDeSincronizacao(codigo: codigo))
        let versao = try #require(arquivo.versao)
        #expect(try ArquivoSincronizado.abrir(versao.dados, com: chave).despesas.count == 1)
        #expect(painel.ultima != nil)
    }
    
    @Test func naoCriaCodigoPorCimaDeUmArquivo() async throws {
        try await gravarNaNuvem(despesa("Do outro"), com: ChaveDeSincronizacao())
        
        await #expect(throws: SincronizacaoDaNuvem.Erro.nuvemJaTemDados) {
            try await self.painel.criarCodigo()
        }
        #expect(try nuvem.codigo() == nil)
    }
    
    @Test func codigoDoOutroAparelhoTrazOsDados() async throws {
        let chave = ChaveDeSincronizacao()
        try await gravarNaNuvem(despesa("Do outro"), com: chave)
        
        try await painel.usar(codigo: chave.codigo.lowercased())
        try await painel.sincronizar(contexto)
        
        #expect(painel.codigo == chave.codigo)
        #expect(painel.recebimento?.texto == "1 novo")
        #expect(try contexto.fetch(FetchDescriptor<Despesa>()).map(\.descricao) == ["Do outro"])
    }
    
    @Test func codigoErradoNaoFicaGuardado() async throws {
        try await gravarNaNuvem(despesa("Do outro"), com: ChaveDeSincronizacao())
        
        await #expect(throws: ArquivoSincronizado.Erro.codigoErrado) {
            try await self.painel.usar(codigo: ChaveDeSincronizacao().codigo)
        }
        await #expect(throws: SincronizacaoDaNuvem.Erro.codigoInvalido) {
            try await self.painel.usar(codigo: "abc")
        }
        #expect(try nuvem.codigo() == nil)
    }
    
    /// Com a base do código antigo, o que falta no arquivo novo pareceria excluído.
    @Test func trocarDeCodigoNaoExcluiNada() async throws {
        try lancar("Só daqui")
        try await painel.criarCodigo()
        try await painel.sincronizar(contexto)
        
        let outra = ChaveDeSincronizacao()
        try await gravarNaNuvem(despesa("Do outro"), com: outra)
        try await painel.usar(codigo: outra.codigo)
        try await painel.sincronizar(contexto)
        
        let descricoes = try contexto.fetch(FetchDescriptor<Despesa>()).map(\.descricao).sorted()
        #expect(descricoes == ["Do outro", "Só daqui"])
    }
    
    @Test func codigoPerdidoSubstituiOArquivo() async throws {
        try await gravarNaNuvem(despesa("Ilegível"), com: ChaveDeSincronizacao())
        
        await #expect(throws: SincronizacaoDaNuvem.Erro.nadaParaEnviar) {
            try await self.painel.substituirNuvem(com: self.contexto)
        }
        
        try lancar("Mercado")
        try await painel.substituirNuvem(com: contexto)
        try await painel.sincronizar(contexto)
        
        #expect(painel.codigo != nil)
        #expect(try contexto.fetch(FetchDescriptor<Despesa>()).map(\.descricao) == ["Mercado"])
    }
    
    // MARK: - Automática
    
    @Test func gravacoesSeguidasViramUmEnvio() async throws {
        try await painel.criarCodigo()
        
        for numero in 1...4 {
            try lancar("Despesa \(numero)")
            painel.agendar(contexto, espera: .milliseconds(30))
        }
        
        try await esperar { painel.ultima != nil }
        #expect(arquivo.envios == 1)
    }
    
    @Test func concluirNaoEsperaOPrazo() async throws {
        try await painel.criarCodigo()
        try lancar("Mercado")
        painel.agendar(contexto, espera: .seconds(60))
        #expect(painel.temPendencia)
        
        await painel.concluir(contexto)
        
        #expect(arquivo.envios == 1)
        #expect(!painel.temPendencia)
    }
    
    @Test func semCodigoNaoFazNada() async throws {
        try lancar("Mercado")
        painel.agendar(contexto, espera: .zero)
        try await Task.sleep(for: .milliseconds(100))
        
        #expect(arquivo.envios == 0)
        #expect(painel.erro == nil)
    }
    
    /// Sem internet, a automática não incomoda; o botão mostra o erro.
    @Test func faltaDeInternetNaoViraAviso() async throws {
        try await painel.criarCodigo()
        arquivo.aoEnviar = { throw URLError(.notConnectedToInternet) }
        
        await #expect(throws: URLError.self) {
            try await self.painel.sincronizar(self.contexto)
        }
        #expect(painel.erro == nil)
        #expect(!painel.ocupada)
    }
    
    @Test func problemaQuePedeAcaoFicaNaTela() async throws {
        try await painel.criarCodigo()
        try await gravarNaNuvem(despesa("Do outro"), com: ChaveDeSincronizacao())
        
        painel.agendar(contexto, espera: .zero)
        
        try await esperar { painel.erro != nil }
        #expect(painel.erro == ArquivoSincronizado.Erro.codigoErrado.localizedDescription)
    }
    
    // MARK: - Formulário aberto
    
    @Test func naoGravaComFormularioAberto() async throws {
        let chave = ChaveDeSincronizacao()
        try await gravarNaNuvem(despesa("Do outro"), com: chave)
        try await painel.usar(codigo: chave.codigo)
        
        var formulario: FormulariosAbertos.Presenca? = formularios.abrir()
        #expect(formulario != nil)
        await #expect(throws: SincronizacaoDaNuvem.Erro.formularioAberto) {
            try await self.painel.sincronizar(self.contexto)
        }
        #expect(try contexto.fetchCount(FetchDescriptor<Despesa>()) == 0)
        
        formulario = nil
        try await painel.sincronizar(contexto)
        #expect(try contexto.fetchCount(FetchDescriptor<Despesa>()) == 1)
    }
    
    // MARK: - Avisos
    
    @Test func conflitosFicamAteLimpar() async throws {
        let chave = ChaveDeSincronizacao()
        var copia = despesa("Mercado")
        try await gravarNaNuvem(copia, com: chave)
        try await painel.usar(codigo: chave.codigo)
        try await painel.sincronizar(contexto)
        
        copia.despesas[0].valor = ValorSalvo(20)
        try await gravarNaNuvem(copia, com: chave)
        let daqui = try #require(try contexto.fetch(FetchDescriptor<Despesa>()).first)
        daqui.valor = 30
        try contexto.save()
        try await painel.sincronizar(contexto)
        try await painel.sincronizar(contexto)
        
        #expect(painel.avisos.count == 1)
        
        let reaberto = PainelDaSincronizacao(nuvem: nuvem,
                                             conta: ContaDropbox(cofre: cofre),
                                             preferencias: preferencias)
        #expect(reaberto.avisos == painel.avisos)
        
        painel.limparAvisos()
        #expect(painel.avisos.isEmpty)
    }
}
