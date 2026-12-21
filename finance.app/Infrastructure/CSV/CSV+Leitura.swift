//
//  CSV+Leitura.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation

extension CSV {
    nonisolated enum ErroLeitura: Error, Equatable {
        case aspasNaoFechadas(linha: Int)
        case textoDepoisDasAspas(linha: Int)
    }
    /// A linha do arquivo em que o registro começa, e os campos dele.
    typealias Registro = (linha: Int, campos: [String])
    
    /// O separador do arquivo, pela primeira linha (o cabeçalho): `;` quando aparece
    /// mais que a vírgula, que é o que o Excel em português grava; senão, a vírgula.
    nonisolated static func detectarSeparador(_ texto: String) -> Unicode.Scalar {
        var virgulas = 0
        var pontosEVirgulas = 0
        
        for c in texto.unicodeScalars {
            if c == "\n" || c == "\r" {
                break
            }
            
            if c == "," {
                virgulas += 1
            } else if c == ";" {
                pontosEVirgulas += 1
            }
        }
        
        return pontosEVirgulas > virgulas ? ";" : ","
    }
    
    nonisolated static func ler(_ texto: String, separador: Unicode.Scalar = ",") throws -> [[String]] {
        try lerRegistros(texto, separador: separador).map { $0.campos }
    }
    
    /// RFC 4180: aspas, separadores e quebras de linha dentro de campos; aceita CRLF, LF ou CR.
    /// O separador é a vírgula, ou o `;` dos arquivos salvos pelo Excel em português.
    nonisolated static func lerRegistros(_ texto: String, separador: Unicode.Scalar = ",") throws -> [Registro] {
        var entrada = Array(texto.unicodeScalars)
        if entrada.first == "\u{FEFF}" { entrada.removeFirst() }      // BOM do Excel
        
        var registros: [Registro] = []
        var campos: [String] = []
        var campo = String.UnicodeScalarView()
        var entreAspas = false
        var acabouDeFecharAspas = false
        var linha = 1
        var linhaDoRegistro = 1
        var linhaDasAspas = 1
        var i = 0
        
        func fecharCampo() {
            campos.append(String(campo))
            campo = String.UnicodeScalarView()
            acabouDeFecharAspas = false
        }
        
        func fecharLinha() {
            fecharCampo()
            registros.append((linhaDoRegistro, campos))
            campos = []
        }
        
        while i < entrada.count {
            let c = entrada[i]
            i += 1
            
            if entreAspas {
                if c == "\"" {
                    if i < entrada.count, entrada[i] == "\"" {
                        campo.append("\"")
                        i += 1
                    } else {
                        entreAspas = false
                        acabouDeFecharAspas = true
                    }
                } else {
                    if c == "\n" || (c == "\r" && (i >= entrada.count || entrada[i] != "\n")) { linha += 1 }
                    campo.append(c)
                }
                continue
            }
            
            switch c {
            case "\"" where campo.isEmpty && !acabouDeFecharAspas:
                entreAspas = true
                linhaDasAspas = linha
            case separador:
                fecharCampo()
            case "\r", "\n":
                if c == "\r", i < entrada.count, entrada[i] == "\n" { i += 1 }
                fecharLinha()
                linha += 1
                linhaDoRegistro = linha
            default:
                if acabouDeFecharAspas { throw ErroLeitura.textoDepoisDasAspas(linha: linha) }
                campo.append(c)
            }
        }
        
        if entreAspas { throw ErroLeitura.aspasNaoFechadas(linha: linhaDasAspas) }
        if !campo.isEmpty || !campos.isEmpty || acabouDeFecharAspas { fecharLinha() }
        return registros
    }
}
