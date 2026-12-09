# ARA 331 — Teoria da Informação (Perl 5.38, só o core)

.PHONY: test build demo version run clean

test:
	prove -Ilib t/

build:
	perl -Ilib -c lib/ARA331/Entropia.pm
	perl -Ilib -c lib/ARA331/Huffman.pm
	perl -Ilib -c lib/ARA331/Codigos.pm
	perl -Ilib -c lib/ARA331/Canal.pm
	perl -Ilib -c lib/ARA331/Web.pm
	perl -Ilib -c lib/ARA331/Demo.pm
	perl -Ilib -c bin/ara331
	chmod +x bin/ara331

demo:
	./bin/ara331 demo

version:
	./bin/ara331 --version

run:
	./bin/ara331 serve

clean:
	rm -rf cover_db
