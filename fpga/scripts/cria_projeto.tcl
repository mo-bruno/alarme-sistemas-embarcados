# cria_projeto.tcl - cria o projeto do alarme G6 no Vivado 2018.2 de uma vez:
# projeto novo, fontes das pastas aulas/ e blocos/, pinos.xdc e Block Design.
# Como rodar: abrir o Vivado e usar  Tools > Run Tcl Script...  neste arquivo.
# O projeto e criado na pasta "vivado", ao lado da pasta scripts.

set aqui [file dirname [file normalize [info script]]]
set raiz [file dirname $aqui]

create_project alarme_g6 [file join $raiz vivado] -part xc7a35tcpg236-1
set_property target_language VHDL [current_project]

add_files [glob [file join $raiz aulas *.vhd]]
add_files [glob [file join $raiz blocos *.vhd]]
add_files -fileset constrs_1 [file join $aqui pinos.xdc]

source [file join $aqui monta_bd.tcl]
