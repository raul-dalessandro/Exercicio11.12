--Estou apagando e recriando a database a cada execução INDO PARA A MASTER para excluir.
use master
drop database Uni5by5_Raul
create database Uni5by5_Raul
use Uni5by5_Raul

create table Livro
(
	ISBN varchar(20) not null,
	Titulo varchar(50)not null,
	Editora varchar(50) null,
	Ano_Publicacao int

	constraint pk_Livro primary key (ISBN)
)

create table Usuario
(
	Id int identity(1,1),
	Nome_Completo varchar(30)not null,
	Telefone nvarchar(13),
	Email varchar (320) not null,
	Data_Cadastro Date default GETDATE()

	constraint pk_Usuario primary key (id)
)

create table Autor
(
	Id int identity(1,1) not null,
	Nome varchar(35) not null,
	Nacionalidade varchar(30)

	constraint pk_Autor primary key(Id)
)

create table Livro_Exemplar
(
	Id int identity(1,1) not null,
	Id_ISBN varchar(20) not null,
	Situacao varchar(20) not null default 'Disponivel'

	constraint pk_Livro_Exemplar primary key(Id),
	constraint fk_Livro_Exemplar_Id_ISBN foreign key (Id_ISBN) references Livro(ISBN)
)

create table Emprestimo
(	
	Id_Usuario int not null,
	Id_Exemplar int not null,
	Id int identity(1,1) not null,
	Situacao Varchar(20) default 'Ativo',
	Data_Emprestimo datetime default GETDATE(),
	Data_Prevista_Devolucao date not null,
	Data_Real_Devolucao date

	constraint pk_Emprestimo primary key (id),
	constraint fk_Emprestimo_Usuario foreign key (Id_Usuario) references Usuario(Id),
	constraint fk_Emprestimo_Exemplar foreign key (Id_Exemplar) references Livro_Exemplar(Id)
)

create table Livro_Autor
(
	Id_Autor int not null,
	Id_ISBN varchar(20) not null

	constraint pk_Livro_Autor primary key(Id_Autor,Id_ISBN),
	constraint fk_Livro_Autor_Id_Autor foreign key (Id_Autor) references Autor(Id),
	constraint fk_Livro_Autor_Id_ISBN foreign key (Id_ISBN) references Livro(ISBN)
)


go
create or alter proc Cadastrar_Livro
	@ISBN varchar(20),
    @Titulo varchar(50),
    @Editora varchar(50) = null,
    @Ano_Publicacao int = null,
    @Quantidade_Exemplares int
as
begin
set nocount on;

 declare @Contador int = 1;

if (@Quantidade_Exemplares < 0)
begin
    print 'A quantidade de exemplares não pode ser negativa!';
    return;
end;
insert into Livro 
(
	ISBN,
	Editora,
	Titulo,
	Ano_Publicacao
)
values 
(
	@ISBN,
	@Editora,
	@Titulo,
	@Ano_Publicacao
)

while @Contador <= @Quantidade_Exemplares
    begin

        insert into Livro_Exemplar 
		(
		Id_ISBN
		)
        values 
		(
		@ISBN
		);
        set @Contador = @Contador + 1;
    end
end
go

create or alter proc Cadastrar_Usuario
	@Nome_Completo varchar(30),
	@Telefone nvarchar(13) = null,
	@Email varchar (320)
as
begin
set nocount on;

	insert into Usuario
	(	
		Nome_Completo,
		Telefone ,
		Email
	)
	values
	(
		@Nome_Completo ,
		@Telefone ,
		@Email 
	)
end
go

create or alter proc Cadastrar_Autor
    @Nome varchar(35),
	@Nacionalidade varchar(30) = null
as
begin
set nocount on;

    insert into Autor	
	(	
		Nome, 
		Nacionalidade
	)
    values 
	(
		@Nome, 
		@Nacionalidade
	)
end
go

create or alter procedure Vincular_Autor_Livro
    @Id_ISBN varchar(20),
    @Id_Autor int
as
begin
set nocount on;

    insert into Livro_Autor 
	(
		Id_ISBN, 
		Id_Autor
	)
    values 
	(
		@Id_ISBN,
		@Id_Autor
	)
end;
go

create or alter procedure Realizar_Emprestimo
	@Id_Usuario int,
	@Id_ISBN varchar(20)
as
begin
set nocount on;

declare 
@Id_Exemplar int 

select 1 
from Usuario
where Id = @Id_Usuario

if (@@ROWCOUNT = 0)
	begin 
		print ('Usuário não encontrado!')
		return
	end

select 1
from Emprestimo
where Id_Usuario = @Id_Usuario
and 
(
Situacao = 'Atrasado'
or  Situacao = 'Ativo'
and Data_Prevista_Devolucao < cast(getdate() as date)
)

if (@@ROWCOUNT != 0)
	begin 
		print ('Usuário possui empréstimo atrasado!')
		return
	end

select 1
    from Livro
    where ISBN = @Id_ISBN

if (@@ROWCOUNT = 0)
	begin 
		print ('Livro não encontrado!')
		return
	end

select top 1 @Id_Exemplar = Id --Pra pegar um exemplar só no select
    from Livro_Exemplar
    where Id_ISBN = @Id_ISBN
    and Situacao = 'Disponivel'


 if (@Id_Exemplar  is null)
    begin
        print ('Nenhum exemplar disponível para empréstimo!');
        return;
    end;

insert into Emprestimo (
    Id_Usuario,
    Id_Exemplar,
    Data_Prevista_Devolucao
)
values (
    @Id_Usuario,
    @Id_Exemplar,
    dateadd(day, 7, cast(getdate() as date))
);

update Livro_Exemplar
    set Situacao = 'Emprestado'
    where Id = @Id_Exemplar;

print 'Empréstimo realizado com sucesso!';
end 
go

create or alter procedure Realizar_Devolucao
	@Id_emprestimo int
as
begin
set nocount on;

declare
	@Id_Exemplar int,
	@Data_Prevista_Devolucao date,
	@Data_Real_Devolucao date

select	
    @Id_Exemplar = Id_Exemplar,
    @Data_Prevista_Devolucao = Data_Prevista_Devolucao,
    @Data_Real_Devolucao = Data_Real_Devolucao
from Emprestimo
where @Id_emprestimo = [Emprestimo].Id

if (@@ROWCOUNT = 0)
    begin
        print 'Empréstimo não encontrado!';
        return
    end

if (@Data_Real_Devolucao is not null)
	begin
		print('Livro já devolvido!')
		return
	end

if (@Data_Prevista_Devolucao < getdate() )
	begin
		update Emprestimo
		set Data_Real_Devolucao = getdate(),
		 Situacao = 'Devolvido com Atraso'
    where Id = @Id_emprestimo
	end

else
	begin
		update Emprestimo
		set Data_Real_Devolucao = getdate(),
		 Situacao = 'Devolvido'
    where Id = @Id_emprestimo
	end

update Livro_Exemplar
    set Situacao = 'Disponivel'
    where Id = @Id_Exemplar

print ('Devolução realizada com sucesso!')
end
go

create or alter proc Atualizar_Emprestimos_Atrasados
as
begin
set nocount on;

    update Emprestimo
    set Situacao = 'Atrasado'
    where Situacao = 'Ativo'
    and Data_Prevista_Devolucao < getdate()
end
go

create or alter proc Adicionar_Exemplares
    @ISBN varchar(20),
    @Quantidade int
as
begin
set nocount on;

    if not exists 
		(
			select 1 
			from Livro 
			where ISBN = @ISBN
		)
			begin
				print ('Livro não encontrado!')
				return
			end

    if (@Quantidade <= 0)
    begin
        print ('A quantidade deve ser maior que zero!')
        return
    end

    declare @Contador int = 1;

    while @Contador <= @Quantidade
    begin
        insert into Livro_Exemplar 
		(
			Id_ISBN
		)
        values 
		(
			@ISBN
		)
        set @Contador = @Contador + 1
    end

    print ('Exemplares adicionados com sucesso!')
end
go


----------------------------------------------------
--!!!!!!!!! Gerei as inserções e casos que poderiam dar errado (casos mais específicos que não pensei) na IA. !!!!!!!!!
----------------------------------------------------


--------------------------------------------------
-- 1. CADASTRAR LIVROS
--------------------------------------------------

-- Livro com dois exemplares
exec Cadastrar_Livro
    @ISBN = '111111',
    @Titulo = 'Livro de Teste',
    @Editora = 'Editora Teste',
    @Ano_Publicacao = 2020,
    @Quantidade_Exemplares = 2;

-- Livro inicialmente sem exemplares
exec Cadastrar_Livro
    @ISBN = '222222',
    @Titulo = 'Livro Sem Estoque',
    @Quantidade_Exemplares = 0;


--------------------------------------------------
-- 2. ADICIONAR EXEMPLARES
--------------------------------------------------

-- Adicionar um exemplar ao segundo livro
exec Adicionar_Exemplares
    @ISBN = '222222',
    @Quantidade = 1;

-- Testar livro inexistente
exec Adicionar_Exemplares
    @ISBN = '999999',
    @Quantidade = 3;

-- Testar quantidade inválida
exec Adicionar_Exemplares
    @ISBN = '111111',
    @Quantidade = 0;


--------------------------------------------------
-- 3. CADASTRAR USUÁRIOS
--------------------------------------------------

exec Cadastrar_Usuario
    @Nome_Completo = 'Joao Silva',
    @Telefone = '16999999999',
    @Email = 'joao@uni5by5.edu.br';

exec Cadastrar_Usuario
    @Nome_Completo = 'Maria Souza',
    @Telefone = null,
    @Email = 'maria@uni5by5.edu.br';

exec Cadastrar_Usuario
    @Nome_Completo = 'Pedro Santos',
    @Telefone = '16988888888',
    @Email = 'pedro@uni5by5.edu.br';


--------------------------------------------------
-- 4. CADASTRAR AUTOR
--------------------------------------------------

exec Cadastrar_Autor
    @Nome = 'Machado de Assis',
    @Nacionalidade = 'Brasileira';


--------------------------------------------------
-- 5. BUSCAR IDS CADASTRADOS
--------------------------------------------------

declare
    @IdJoao int,
    @IdMaria int,
    @IdPedro int,
    @IdAutor int,
    @IdEmprestimoJoao int,
    @IdEmprestimoMaria int,
    @IdEmprestimoPedro int;

select @IdJoao = Id
from Usuario
where Email = 'joao@uni5by5.edu.br';

select @IdMaria = Id
from Usuario
where Email = 'maria@uni5by5.edu.br';

select @IdPedro = Id
from Usuario
where Email = 'pedro@uni5by5.edu.br';

select @IdAutor = Id
from Autor
where Nome = 'Machado de Assis';


--------------------------------------------------
-- 6. VINCULAR AUTOR E LIVRO
--------------------------------------------------

exec Vincular_Autor_Livro
    @Id_ISBN = '111111',
    @Id_Autor = @IdAutor;


--------------------------------------------------
-- 7. TESTAR REALIZAR_EMPRESTIMO
--------------------------------------------------

-- João pega o primeiro exemplar do livro 111111
exec Realizar_Emprestimo
    @Id_Usuario = @IdJoao,
    @Id_ISBN = '111111';

-- Guardar o ID do empréstimo de João
select @IdEmprestimoJoao = max(Id)
from Emprestimo
where Id_Usuario = @IdJoao;

-- Maria pega o segundo exemplar do livro 111111
exec Realizar_Emprestimo
    @Id_Usuario = @IdMaria,
    @Id_ISBN = '111111';

-- Guardar o ID do empréstimo de Maria
select @IdEmprestimoMaria = max(Id)
from Emprestimo
where Id_Usuario = @IdMaria;

-- Pedro tenta pegar o livro 111111
-- Deve ser recusado porque não há exemplares disponíveis
exec Realizar_Emprestimo
    @Id_Usuario = @IdPedro,
    @Id_ISBN = '111111';

-- Testar livro inexistente
exec Realizar_Emprestimo
    @Id_Usuario = @IdPedro,
    @Id_ISBN = '999999';

-- Testar usuário inexistente
exec Realizar_Emprestimo
    @Id_Usuario = 999999,
    @Id_ISBN = '111111';


--------------------------------------------------
-- 8. TESTAR REALIZAR_DEVOLUCAO
--------------------------------------------------

-- João devolve o livro
exec Realizar_Devolucao
    @Id_emprestimo = @IdEmprestimoJoao;

-- Tentar devolver novamente
exec Realizar_Devolucao
    @Id_emprestimo = @IdEmprestimoJoao;

-- Testar empréstimo inexistente
exec Realizar_Devolucao
    @Id_emprestimo = 999999;


--------------------------------------------------
-- 9. TESTAR NOVO EMPRÉSTIMO APÓS DEVOLUÇÃO
--------------------------------------------------

-- Pedro agora consegue pegar o livro 111111
-- porque João devolveu seu exemplar
exec Realizar_Emprestimo
    @Id_Usuario = @IdPedro,
    @Id_ISBN = '111111';


--------------------------------------------------
-- 10. TESTAR EMPRÉSTIMO ATRASADO
--------------------------------------------------

-- Pedro pega o livro 222222
exec Realizar_Emprestimo
    @Id_Usuario = @IdPedro,
    @Id_ISBN = '222222';

-- Buscar o ID desse empréstimo
select @IdEmprestimoPedro = max(E.Id)
from Emprestimo E
inner join Livro_Exemplar LE
    on E.Id_Exemplar = LE.Id
where E.Id_Usuario = @IdPedro
and LE.Id_ISBN = '222222';

-- Simular atraso de três dias
update Emprestimo
set Data_Prevista_Devolucao = dateadd(day, -3, getdate())
where Id = @IdEmprestimoPedro;

-- Atualizar empréstimos atrasados
exec Atualizar_Emprestimos_Atrasados;

-- Conferir situação do empréstimo
select *
from Emprestimo
where Id = @IdEmprestimoPedro;

-- Pedro tenta pegar outro livro

-- Deve ser bloqueado por possuir empréstimo atrasado
exec Realizar_Emprestimo
    @Id_Usuario = @IdPedro,
    @Id_ISBN = '111111';

-- Pedro devolve o livro atrasado
exec Realizar_Devolucao
    @Id_emprestimo = @IdEmprestimoPedro;


--------------------------------------------------
-- 11. TESTAR QUANTIDADE NEGATIVA
--------------------------------------------------

exec Cadastrar_Livro
    @ISBN = '333333',
    @Titulo = 'Livro Inválido',
    @Quantidade_Exemplares = -2;


--------------------------------------------------
-- 12. CONSULTAS FINAIS
--------------------------------------------------

-- Todos os livros
select *
from Livro;

-- Todos os usuários
select *
from Usuario;

-- Todos os autores
select *
from Autor;

-- Todos os relacionamentos entre livros e autores
select *
from Livro_Autor;

-- Quantidade de exemplares de cada livro
select
    L.ISBN,
    L.Titulo,
    count(LE.Id) as Quantidade_Exemplares
from Livro L
left join Livro_Exemplar LE
    on L.ISBN = LE.Id_ISBN
group by L.ISBN, L.Titulo;

-- Empréstimos com usuário e livro
select
    E.Id,
    U.Nome_Completo,
    L.Titulo,
    E.Data_Emprestimo,
    E.Data_Prevista_Devolucao,
    E.Data_Real_Devolucao,
    E.Situacao
from Emprestimo E
inner join Usuario U
    on E.Id_Usuario = U.Id
inner join Livro_Exemplar LE
    on E.Id_Exemplar = LE.Id
inner join Livro L
    on LE.Id_ISBN = L.ISBN;

-- Situação individual dos exemplares
select
    LE.Id,
    L.Titulo,
    LE.Situacao
from Livro_Exemplar LE
inner join Livro L
    on LE.Id_ISBN = L.ISBN;

-- Autores e seus livros
select
    A.Nome as Autor,
    L.Titulo as Livro
from Autor A
inner join Livro_Autor LA
    on A.Id = LA.Id_Autor
inner join Livro L
    on LA.Id_ISBN = L.ISBN;

-- 1. Consultar todos os livros
select * from Livro;


-- 2. Consultar todos os usuarios
select * from Usuario;


-- 3. Consultar todos os autores
select * from Autor;


-- 4. Consultar todos os emprestimos
select * from Emprestimo;


-- 5. Consultar os exemplares de cada livro
select
    L.ISBN,
    L.Titulo,
    LE.Id,
    LE.Situacao
from Livro L
inner join Livro_Exemplar LE
    on L.ISBN = LE.Id_ISBN;


-- 6. Consultar livros e seus autores
select
    L.ISBN,
    L.Titulo,
    A.Nome as Autor
from Livro L
inner join Livro_Autor LA
    on L.ISBN = LA.Id_ISBN
inner join Autor A
    on LA.Id_Autor = A.Id;

