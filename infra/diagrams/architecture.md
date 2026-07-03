# Architecture — single-region baseline

```mermaid
flowchart TB
    user([User])

    subgraph aws["AWS account · region: var.region (e.g. eu-west-3)"]
        direction TB

        subgraph vpc["VPC 10.0.0.0/16"]
            direction TB
            igw[Internet Gateway]

            subgraph publicAZ1["Public subnet · AZ 1 (10.0.0.0/24)"]
                ec2a["EC2 (NestJS)<br/>SERVER_INSTANCE_ID=…"]
            end
            subgraph publicAZ2["Public subnet · AZ 2 (10.0.1.0/24)"]
                ec2b["EC2 (NestJS)<br/>SERVER_INSTANCE_ID=…"]
            end

            subgraph privateAZ1["Private subnet · AZ 1 (10.0.10.0/24)"]
                rdsA[(RDS MySQL primary)]
            end
            subgraph privateAZ2["Private subnet · AZ 2 (10.0.11.0/24)"]
                rdsB[(standby — multi-AZ option)]
            end

            alb["Application Load Balancer<br/>sticky sessions · health /health/liveness"]
            asg(("Auto Scaling Group<br/>min=2 · max=4 · target CPU 60%"))

            igw --> alb
            alb --> ec2a
            alb --> ec2b
            asg -.manages.-> ec2a
            asg -.manages.-> ec2b
            ec2a -- 3306 --> rdsA
            ec2b -- 3306 --> rdsA
            rdsA -. multi-AZ .-> rdsB
        end

        sm["Secrets Manager<br/>db-password<br/>app-session"]
        s3["S3 artifacts bucket<br/>web-app.tgz"]
        cw["CloudWatch alarms + SNS<br/>email → admin"]
        ssm[SSM Session Manager]

        ec2a -. IAM: GetSecretValue .- sm
        ec2b -. IAM: GetSecretValue .- sm
        ec2a -. IAM: GetObject .- s3
        ec2b -. IAM: GetObject .- s3
        ec2a -. metrics .- cw
        ec2b -. metrics .- cw
        rdsA -. metrics .- cw
        ec2a -. shell access .- ssm
        ec2b -. shell access .- ssm
    end

    user -- 80/443 --> igw
    cw -- email --> admin([Admin])
```

## Trust boundaries

| From → To | Allowed |
|---|---|
| Internet → ALB | 80, 443 |
| ALB → EC2 | 3000 (sticky cookie) |
| EC2 → RDS | 3306 |
| EC2 → Secrets Manager / S3 / CloudWatch | via IAM, public AWS endpoints |
| Internet → EC2 directly | **denied** (SG only allows ALB SG) |
| Internet → RDS | **denied** (private subnet, no public IP) |
| EC2 → EC2 | not needed; the app is stateless beyond the DB |

## Bonus variants

When `secondary_region != null` the same regional stack is duplicated and Route53 latency-routing fronts both ALBs. When `enable_https = true` the HTTP listener redirects to HTTPS and an ACM cert is attached. See `architecture-multiregion.png` (rendered separately) for the full bonus topology.

## Render

GitHub renders the Mermaid block above natively. To produce a PNG:

```sh
pnpm dlx @mermaid-js/mermaid-cli -i architecture.md -o architecture.png
```
