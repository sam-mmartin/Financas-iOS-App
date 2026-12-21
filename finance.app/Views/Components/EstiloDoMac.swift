//
//  EstiloDoMac.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import SwiftUI

/// Palavras que mudam entre o iPhone e o Mac.
nonisolated enum Palavra {
    #if os(iOS)
    static let toque = "Toque"
    #else
    static let toque = "Clique"
    #endif
}

/// Lista de seções com título e rodapé. No Mac, a `List` corta o rodapé em uma linha e
/// estica tudo sem agrupar; o formulário agrupado tem a cara dos Ajustes do Sistema.
struct ListaAgrupada<Conteudo: View>: View {
    @ViewBuilder let conteudo: Conteudo
    
    var body: some View {
        #if os(iOS)
        List {
            conteudo
        }
        #else
        Form {
            conteudo
        }
        .formStyle(.grouped)
        .labelStyle(RotuloAlinhado())
        #endif
    }
}

#if os(macOS)
/// Ícones com a mesma largura, para os textos começarem na mesma coluna. A `List` faz
/// isso sozinha; o formulário, não.
private struct RotuloAlinhado: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.icon
                .frame(width: 22)
            configuration.title
        }
    }
}
#endif

/// O que muda na aparência no Mac. No iPhone, nada disto tem efeito.
extension View {
    /// Para o `Button` que ocupa uma linha de lista: no Mac, o padrão é desenhar um
    /// botão com borda em cada linha.
    func linhaClicavel() -> some View {
        #if os(macOS)
        buttonStyle(EstiloDeLinha())
        #else
        self
        #endif
    }
    
    /// O menu do botão direito. No iPhone, as mesmas ações estão no deslizar.
    func menuDaLinha<Itens: View>(@ViewBuilder _ itens: () -> Itens) -> some View {
        #if os(macOS)
        contextMenu(menuItems: itens)
        #else
        self
        #endif
    }
    
    /// Os campos em grupos, como nos Ajustes do Sistema, e as datas com calendário.
    func estiloDeFormulario() -> some View {
        #if os(macOS)
        formStyle(.grouped)
            .datePickerStyle(.compact)
        #else
        self
        #endif
    }
    
    /// No Mac, uma folha sem tamanho encolhe até o mínimo do conteúdo.
    func tamanhoDaFolha(largura: CGFloat = 500, altura: CGFloat = 560) -> some View {
        #if os(macOS)
        frame(minWidth: largura, idealWidth: largura, minHeight: altura, idealHeight: altura)
        #else
        self
        #endif
    }
}

#if os(macOS)
private struct EstiloDeLinha: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Linha(configuration: configuration)
    }
    
    struct Linha: View {
        let configuration: ButtonStyleConfiguration
        
        @Environment(\.isEnabled) private var ligado
        @State private var sobre = false
        
        private var realce: Double {
            guard ligado else {
                return 0
            }
            
            return configuration.isPressed ? 0.12 : sobre ? 0.06 : 0
        }
        
        var body: some View {
            configuration.label
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 6)
                .padding(.horizontal, 8)
                .background(Color.primary.opacity(realce), in: .rect(cornerRadius: 8))
                .opacity(ligado ? 1 : 0.4)
                .contentShape(.rect)            // a linha toda responde, e não só o texto
                .onHover { sobre = $0 }
        }
    }
}
#endif
