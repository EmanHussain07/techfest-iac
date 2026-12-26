# Viva - sawal aur jawab (Tech Fest IaC)

## Bunyadi
**Is project mein kya banaya?**  Terraform se AWS network + 3 EC2 (2 web + 1 load balancer), Ansible se Nginx aur Tech Fest page. Ek command se banta hai, ek se delete.

**IaC kya hai, fayda?**  Infrastructure ko code mein likhna: repeatable, Git mein history, har dafa same result, manual galti nahi, destroy se paise bachte hain.

**Terraform aur Ansible mein farq?**  Terraform = infrastructure *banata* hai (VPC, EC2). Ansible = server *ke andar* software configure karta hai (Nginx, page). Terraform ke output IPs Ansible inventory banate hain.

## Network
**VPC CIDR kyun 10.0.0.0/16?**  Private range, 65k IPs, aage subnets ki jagah. Subnets 10.0.1.0/24 aur 10.0.2.0/24 (254 IPs each, kaafi).

**Do subnets, alag AZ kyun?**  Ek AZ kharab ho to doosra chalta rahe; lab ki shart bhi hai.

**Public subnet kya hoti hai?**  Jiska route table 0.0.0.0/0 ko Internet Gateway par bhejta hai, aur instances ko public IP milti hai.

**NAT gateway kyun nahi?**  Paise lagte hain (per hour). Servers public subnet mein hain, IGW se hi packages install ho jate hain.

**Internet Gateway / Route table ka kaam?**  IGW VPC ko internet se jorta hai; route table batata hai traffic kidhar jaye.

## Security
**Security group kya hai?**  Instance ke liye virtual firewall (stateful). Humne: 22 sirf meri IP se, 80 sab se.

**Meri IP kaise pata chali?**  `data "http"` se checkip.amazonaws.com, `/32` ke sath. (Ya `admin_cidr` variable.)

**Private key kahan hai?**  Sirf `~/.ssh/techfest_key` par. Terraform ko sirf public key milti hai. `.gitignore` mein block.

**State file mein secrets ho sakte hain, kya kiya?**  S3 bucket private, versioning on, AES256 encryption, public access block. State Git mein kabhi nahi.

**IMDSv2 kya hai?**  Instance metadata ka token-based access; SSRF se bachata hai. `http_tokens = required`.

**Kamzori/trade-off?**  Web servers par bhi port 80 sab ke liye khula (lab ki shart); production mein sirf LB ke SG se. LB single point of failure; HTTP only.

## Terraform
**Remote state kyun?**  Team sharing, laptop kho jaye to state safe, locking. S3 `use_lockfile` se do log ek sath apply na karein.

**Bucket Terraform se kyun nahi banaya?**  Warna `destroy` apni hi state delete kar deta (chicken-and-egg). Script `bootstrap-state.sh` se banta hai.

**count aur variables?**  `count = var.server_count` se servers ki tadad; subnet `count.index % length(subnets)` se alag AZ mein.

**Validation rule?**  `server_count` 2-4, `instance_type` sirf t2/t3.micro (free tier), region/CIDR format.

**terraform init / plan / apply / destroy?**  init: providers + backend; plan: kya badlega dikhata hai; apply: banata hai; destroy: sab hata deta hai.

**`terraform plan` ne "No changes" kyun dikhaya?**  Real infra aur code/state same hain.

**default_tags kyun?**  Har resource par Project/Owner/ManagedBy; console mein dhoondna aur cost track karna asan.

## Ansible
**Inventory kya hai, kaise bani?**  Hosts ki list. `make inventory` -> `terraform output -json` + jq se `inventory.ini`.

**Ping module?**  ICMP ping nahi; SSH + Python check karta hai. SUCCESS/pong = connection theek.

**Idempotency kya hai?**  Playbook dobara chalane par kuch na badle: `changed=0`. Modules (apt, copy, template, service) pehle state check karte hain.

**Roles kyun?**  common (update, nginx install), webserver (page + config), nginx_lb (upstream). Reusable aur saaf. Yehi mera extra feature hai.

**Handler kya hai?**  Sirf tab chalta jab task ne change kiya (jaise nginx reload).

**Page par hostname kaise aata hai?**  Jinja2 template `index.html.j2` mein `ansible_facts['hostname']`.

## Load balancer
**Nginx LB kyun, ALB kyun nahi?**  Sasta, Lab 12 jaisa, samjhana asan; naye account par ALB ka masla ho sakta hai. ALB managed aur multi-AZ hota hai (trade-off).

**Round robin?**  Requests baari baari web-1, web-2 ko. `max_fails/fail_timeout` se mara hua server skip.

**Refresh par alag server kaise dikhta?**  Page par label web-1/web-2; `make check-lb` 6 dafa curl karta hai.

## Cost aur cleanup
**Paise kaise bachaye?**  t3.micro, 8GB disk, no NAT, 2-4 servers cap, kaam ke baad destroy, tags.

**Destroy ke baad kya check kiya?**  EC2 console: instances terminated; Load Balancers: khali (humne ELB use hi nahi kiya, Nginx EC2 hai). State bucket rakha, baad mein `delete-state-bucket.sh`.

## Extra: GitHub Actions
`validate.yml` har push par `terraform fmt -check`, `init -backend=false`, `validate` aur ansible syntax-check chalata hai.
