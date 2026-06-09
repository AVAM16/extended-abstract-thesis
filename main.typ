#import "@preview/charged-ieee:0.1.4": ieee
#import "@preview/zero:0.6.1": num, set-group, set-num, set-round

#set-group(
  size: 3,
  separator: sym.space.thin,
)

#set-num(math: false)

#set-round(mode: "places", precision: 3, pad: false)

#show: ieee.with(
  title: [InteropPatterns: A Data-Driven Analysis of Interoperability Protocols and Cross-Chain Transaction Patterns],
  abstract: [
    Decentralized finance (DeFi) has spurred the rapid proliferation of heterogeneous blockchain networks, necessitating cross-chain communication protocols to bridge assets and state. However, the lack of standardization and granularity in existing cross-chain metrics makes tracking network behaviors, transaction flows, and security threats highly challenging. This paper presents InteropPatterns, an end-to-end framework to ingest, model, and analyze cross-chain transaction (CCTX) patterns using a data-driven graph approach. Bypassing proprietary APIs and data aggregators, InteropPatterns utilizes direct node access to ingest over 11.28 million matched cross-chain transactions representing 28.20 billion USD in volume across five bridges and twelve blockchains. We map this multi-chain transaction network into a highly optimized Neo4j graph database containing over 3.61 million address-chain entities. Utilizing unsupervised graph techniques—including Strongly Connected Components, weakly connected communities, and personalized PageRank conductance sweeps—we systematically detect and evaluate potential security anomalies. Specifically, our heuristics identify 221 multi-hop mixing paths, characterize artificial Total Value Locked (TVL) generation, and isolate clusters of Sybil activity, wash trading cycles, smurfing structures, and fast drainer phishing schemes. Our findings reveal that manipulators tightly concentrate capital within single-bridge boundaries to optimize yield, and highlight a pronounced operational preference of malicious drainers for specific Layer-2 destination environments.
  ],
  authors: (
    (
      name: "Artur Martins",
      department: [Researcher],
      organization: [INESC-ID],
      location: [Lisbon, Portugal],
      email: "artur.martins@tecnico.ulisboa.pt",
    ),
  ),
  index-terms: ("Blockchain", "Interoperability", "Cross-Chain Communication"),
  bibliography: bibliography("refs.bib"),
)

= Introduction
Blockchain architectures are traditionally monolithic and isolated, creating independent ecosystems incapable of native communication @Li:2023. As the decentralized ecosystem proliferated, interoperability mechanisms—bridges, relays, and cross-chain message-passing networks—became vital to bridge assets and state across distinct networks @Wei:2022. Early conceptual mechanisms, such as Ripple's Interledger Protocol (ILP) in 2012 @vanGlabbeek2023 and early notary frameworks @Haugum:2022, set the foundation for contemporary protocols. Vitalik Buterin's landmark 2016 work, *Chain Interoperability*, formalized the taxonomy of these solutions @Wei:2022. However, cross-chain communication has introduced severe systemic risks, with security incidents inflicting over 3 billion USD in cumulative losses as of 2024 @Rafael:2024.

Beyond overt security breaches, public blockchain metrics are heavily distorted. Popular ecosystem aggregators fail to provide granular, real-time tracking, and published numbers like Total Value Locked (TVL) are frequently inflated by double-counting or multi-hop synthetic transaction rings @Saggese:2025. This paper introduces InteropPatterns, a data engineering and graph analytics solution focused on extracting actionable intelligence directly from raw blockchain events. We investigate how to systematically ingest multi-chain data without third-party dependencies, model heterogeneous flows, and deploy unsupervised graph techniques to surface malicious behaviors.

= Background & Taxonomy
Evaluating cross-chain solutions requires a rigorous understanding of the underlying blockchain topologies, execution environments, and trust trade-offs.

== The Interoperability Trilemma
The design space of cross-chain systems is bound by the *Interoperability Trilemma* @Rafael:2024. This model states that any cross-chain protocol can achieve at most two of the following properties:
1. *Trustlessness:* Relying solely on the security assumptions of the underlying chains without trusting a third-party intermediary.
2. *Extensibility:* The ability to easily integrate new blockchains and execution environments with minimal architectural changes.
3. *Generalizability:* The capacity to support arbitrary data and state transfers, rather than being restricted to specific asset types or bridges.

These constraints lead to distinct trade-offs in verification models, which generally fall into three categories:
- *State Validation:* Verifying source-chain state directly on the destination chain using light clients or validity proofs. It represents the highest trustlessness but suffers from low extensibility due to different consensus models and high gas costs.
- *Consensus Verification:* Verifying consensus proofs from the origin network directly on-chain, requiring similar overhead.
- *Third-Party Attestation:* Delegating verification to an external network of oracles, validators, or multi-signature nodes. This maximizes extensibility and generalizability at the expense of trustlessness, introducing single points of failure.

These trust boundaries govern leading protocols. Circle's CCTP combines native source-chain burns with trusted attestation and automated relays @CCTP:2025; Chainlink's CCIP targets general application interoperability through a decentralized oracle routing layer; and Stargate Finance leverages unified liquidity pools shared across messaging substrates. Managing this heterogeneity requires matching execution parameters, transaction schemas, and finality rules (optimistic vs. full-finality) across Layer-1 settlement layers and Layer-2 rollups (e.g., optimistic and zero-knowledge architectures) @Gudgeon:2020 @Singh:2020.

== Smart Contracts & Event Decoding
For Ethereum Virtual Machine (EVM) and Solana environments, cross-chain communication is driven by smart contracts. When a user or application triggers a cross-chain transfer, the transaction's `calldata` is interpreted by the target smart contract, which updates state and emits specific logs (events) @Zheng:2020. An Application Binary Interface (ABI) defines how to serialize parameters (e.g., recipient address, asset amount, destination domain) to and from bytecode.
To reconstruct a cross-chain transfer, we must decode these event logs by matching the topic hash (Keccak-256 hash of the event signature) with its corresponding ABI schema. This lets us extract unique identifiers, such as transfer nonces, ensuring transaction matching across heterogeneous ledgers with absolute certainty.

== Total Value Locked and Volume Metrics
Total Value Locked (TVL) serves as the primary metric for assessing the economic scale of decentralized finance (DeFi) protocols and bridges. However, standard TVL calculations are heavily prone to the *double counting problem* @Saggese:2025. Double counting occurs when derivative assets—such as liquid staking tokens (LSTs), interest-bearing assets, or synthetic multi-hop tokens—are recursively deposited, inflating perceived liquidity.
Furthermore, popular aggregators rely partly on off-chain servers or customized, non-standard balance functions, compromising verifiability @Saggese:2025. This vulnerability motivates the use of on-chain, transactional metrics (transaction count and USD volume) extracted directly from raw blockchain logs, providing a transparent and verifiable alternative to traditional TVL estimates.

= Related Work
The emerging field of cross-chain transaction (CCTX) analysis is characterized by a rapid evolution from manual tracing of exploits to automated, large-scale empirical studies. Key contributions in this space fall into three main areas: CCTX data extraction frameworks, rule-based security monitors, and abnormal account detection.

_XChainDataGen (XCDG)_ @Andre:2025 is a modular and extensible framework that extracts cross-chain data across 5 bridges and 11 blockchains. While XCDG enables reproducible experiments and highlights critical latency-security trade-offs, its scope is restricted to EVM-compatible networks and lacks any downstream security analytics.

_XChainWatcher_ @Andre:xchainwatcher proposes a pluggable monitoring framework leveraging a Datalog-based execution engine to enforce cross-chain invariant rules. Although it successfully detected Nomad and Ronin finality violations and attack patterns across an 81K transaction corpus, its rule-modeling process remains highly manual and tightly coupled to specific bridge semantics, limiting its scalability.

_CrossAAD_ @Lin:2025 implements a machine learning approach to identify abnormal cross-chain accounts. Using a dataset of 425K transactions crawled from the now-defunct Multichain bridge, the authors engineered nineteen statistical features and utilized XGBoost classifiers. While achieving robust predictive precision, the study's generalizability is constrained by its focus on a single, deprecated protocol. Similarly, _BlockMAP_ @Cao:2025 presents a real-world corpus of 200K transactions to analyze temporal trends and circular transfers, but is entirely limited to the MAP protocol's single-bridge architecture.

_CCTX Dataset and CrossAlert_ @Hu:2024 represents the largest measurement study to date, collecting over 80 million transactions from 13 bridges using explorers and Go-Ethereum nodes. To detect misbehaviors, they developed _CrossAlert_—a system that integrates token inspection and transaction replaying to uncover fake tokens and unmatched transactions. Despite its scale, maintaining full simulation capabilities incurs high storage costs, and the framework relies primarily on manual labels and standard heuristics rather than graph-based topological clustering to uncover coordinated malicious behaviors.

By contrast, InteropPatterns introduces a multi-bridge graph database representation, deploying unsupervised community detection and structural conductance metrics to expose coordinated malicious behaviors (such as wash trading and cross-chain mixing) without requiring costly simulation nodes or relying on static explorer labels.

= Data Collection Architecture
To guarantee absolute data integrity and granularity, InteropPatterns bypasses proprietary APIs, centralized web explorers, and historical aggregators. These traditional data sources impose severe constraints, including rate-limiting, significant latency, and lack of historical completeness @Shankar:2024. Instead, InteropPatterns establishes an autonomous transaction searcher using *Direct Node Access* over EVM and Solana execution environments.

== Pipeline Phases
The engineered data collection pipeline implements a rigorous *8-stage architecture*:
1. *RPC Selection:* Identifying stable, high-performance Remote Procedure Call (RPC) endpoints for each target chain using indexing directories like `chainlist.org` to handle high concurrency.
2. *Block Number Selection:* Mapping the specific temporal search ranges to exact block numbers via block-to-time lookup scripts (e.g., `findblock.xyz`).
3. *Log Retrieval:* Querying nodes directly for event logs filtered by known smart contract addresses of the target cross-chain bridges.
4. *Receipt Retrieval:* Downloading transaction receipts to verify execution success status and gas consumption parameters.
5. *Event Retrieval:* Isolating bridge-specific transfer events from raw transaction paths.
6. *Data Decoding:* Utilizing Application Binary Interfaces (ABIs) and type-inference heuristics to parse fields such as sender, recipient, token type, and unique transfer identifiers.
7. *Transaction Matching:* Aligning origin transfer initiation events with destination completion events across distinct networks by tracking nonces and transfer hashes.
8. *Data Storage:* Normalizing and recording matched transactions inside a highly performant schema.

== Implementation and Scalability
To validate the collection pipeline, a lightweight prototype was initially constructed in Rust using the `alloy` framework and `sqlx`. While highly concurrent, a more flexible, production-grade ingestion engine was adapted from XChainDataGen (XCDG) in Python @Andre:2025.

The dataset used in this work was obtained from a large-scale collection run spanning June to December 2024. It covers exactly 5 configurations across 4 prominent protocols: Circle CCTP, Chainlink CCIP, Across Protocol, and Stargate Finance (operating in Taxi mode). The Stargate Bus configuration was intentionally excluded because it utilizes batched state updates that bundle multiple independent user transfers into a single transaction, obfuscating individual user-level interactions and blocking granular matching.

The target networks include twelve major blockchains: Ethereum, Avalanche, BNB Chain, Base, Linea, Scroll, Optimism, Arbitrum, Polygon, Ronin, and Gnosis. The raw data, delivered as PostgreSQL database dumps, was imported locally in approximately 11 minutes.

== Graph Normalization
Relational schemas struggle with deep multi-hop traversals due to expensive recursive join operations. To support high-performance path queries, the matched transactions were mapped into a `Neo4j` graph environment using optimized batch import utilities.

For data manipulation, the pipeline utilizes the `polars` library in Python, extracting data via the `read_database_uri` function over the novel `ADBC` (Arrow Database Connectivity) engine. ADBC completely bypasses the socket-level overhead of traditional ORMs (like SQLAlchemy) and outpaces specialized engines like `connectorx`, reducing the graph database conversion time to under five minutes.

=== Graph Schema Definition
The normalized graph database is modeled with a simple yet expressive schema:
- *User Nodes:* Each node represents a unique entity defined by its blockchain address and network, having the properties:
  - `address`: The on-chain address of the user.
  - `blockchain`: The specific blockchain network (e.g., Ethereum, Arbitrum, Base).
- *SENT Relationships:* Directed edges representing CCTXs from a source user to a destination user, having the properties:
  - `amount_usd`: The fiat value of the transaction in USD.
  - `src_timestamp` / `dst_timestamp`: Unix timestamps on the source and destination chains.
  - `src_fee_usd` / `dst_fee_usd`: Transaction fees in USD.
  - `src_transaction_hash` / `dst_transaction_hash`: Transaction hashes.
  - `bridge`: The cross-chain bridge protocol utilized (CCTP, CCIP, Across, Stargate).

The finalized graph database consists of exactly *#num[11285753]* CCTXs, transporting a total value of *28.20 billion USD*. Structurally, the network represents *#num[3612029]* unique nodes linked by *#num[7759703]* directed relationships.

= Graph Analytics & Behavioral Detection

== Cross-Chain Mixing Heuristics
Malicious entities routinely utilize multi-hop cross-chain paths to obfuscate the flow of illicit funds, separating the criminal origin from the eventual cash-out point. To systematically flag potential mixing paths without a priori labels, we implemented a precise heuristic query using Neo4j's APOC path expansion libraries. The query isolates transaction paths matching the following unweighted topological filters:
- `min_hops`: 3,
- `max_hops`: $inf$,
- `min_distinct_bridges`: 2,
- `max_time_diff`: #num[86400] seconds (1 day maximum constraint between sequential hops),
- `max_amount_variation`: #num[1000] units (to track value consistency across hops).

The path traversal query surfaced exactly *221 high-confidence mixing paths* inside the dataset. The maximum path length reached an astonishing *43 sequential hops*, weaving across a maximum of *3 different bridge families*. Analysis of these mixing vectors indicates a heavy corridor concentration, dominated heavily by transitions moving from Base to Arbitrum and within Arbitrum to Arbitrum loops, highlighting where obfuscation efforts concentrate.

== Community Detection and Artificial TVL
To expose artificial volume inflation—synthetic circular transactions executed solely to manipulate bridge usage metrics or farm incentives—we evaluated the transaction network using unsupervised community detection algorithms. We established a strict structural heuristic: any valid artificial transaction ring must reside within a community containing fewer than 5,000 distinct nodes, filtering out massive organic clusters.

To scientifically test the performance of community detection in isolating these artificial CCTXs, we evaluated the structural isolation of candidate networks using a conductance sweep analysis @Andersen:2007. Because obfuscation rings and fraudulent networks typically limit their exposure to the broader graph, their true communities should exhibit low conductance—meaning the vast majority of their transaction volume is strictly internal. To verify this, we took the core loops identified by each algorithm, expanded them to include their immediate 1-hop neighborhoods (to minimize computational complexity), and ranked the nodes using Personalized PageRank @Brin:1998.

The Personalized PageRank update for a node $A$ can be expressed as:
$
  "PR"(A) = (1-d)v_A + d sum_(T in M_A) "PR"(T)/C(T)
$ <page_rank_formula>

Where $d$ is the damping factor, set to 0.85; $M_A$ is the set of nodes pointing to $A$, and $C(T)$ is the out-degree of node $T$. The personalization vector $v_A$ is defined as $v_A = 1 slash abs(S)$ if node $A$ belongs to our original community core $S$, and $v_A = 0$ otherwise. This ensures that the random walk constantly restarts within the suspected community, keeping the highest scores localized strictly to the relevant neighborhood.

By iteratively calculating the conductance across these clusters, we can plot a profile that reveals the optimal mathematical boundary of each suspected fraud community. Conductance ($Phi$) evaluates the proportion of a cluster's transaction volume that leaks outside of its boundaries. For a given set of nodes $S$, the conductance is defined as:
$
  Phi(S) = "Cut"(S) / "Vol"(S)
$ <conductance_formula>

Where $"Cut"(S)$ is the total weight of the edges with exactly one endpoint in $S$ and the other endpoint outside of $S$, and $"Vol"(S)$ is the total volume (sum of degrees or transaction weights) of all nodes within the set $S$. A strict obfuscation ring isolating its funds will naturally seek to minimize this ratio, yielding a low conductance close to $0$.

=== Evaluation of Algorithms
Initially, three distinct community detection algorithms were evaluated over the global graph topology:

1. *Weakly Connected Components (WCC):* WCC groups nodes that are reachable from each other regardless of edge direction @Anderson:1991. The global sweep identified #num[163027] components. The largest component meeting our threshold filter contained #num[1339] nodes and #num[1339] edges. Using the PageRank sweep, WCC achieved a Median Optimal Conductance of *0.209*, pruning an average of *21.68* peripheral nodes. Out of the top 500 cores, *428* met the high-confidence modularity threshold ($Phi < 0.35$).
2. *Louvain Modularity:* Louvain is a hierarchical clustering algorithm that optimizes modularity density @Lu:2015. It generated #num[244091] communities, where the largest sub-5,000 node community contained #num[1614] nodes and #num[7717] edges. It achieved a Median Optimal Conductance of *0.253*, requiring the pruning of a massive *2659.41* peripheral nodes on average. Only *274* of the top 500 communities met the high-confidence modularity threshold, indicating a higher false-positive rate.
3. *Strongly Connected Components (SCC):* SCC identifies subgraphs where a directed path exists between every pair of nodes @Mehlhorn:2017. Because substantial capital is rarely abandoned in transit, artificial volume loops require funds to be cycled back to the originating address or an entity under the same controller, forming closed, directed topological loops. SCC identified #num[34655] strongly connected components, with the largest containing 194 nodes and 337 edges. The optimal subgraphs yielded a Median Optimal Conductance of *0.208*, requiring the pruning of only *15.25* peripheral nodes, and *417* communities met the modularity threshold.

To measure the structural isolation and evaluate whether these communities represent single-bridge loops, we calculated the Average Dominant Bridge Proportion. Let $C$ be the set of all evaluated communities, and let $T_c$ be the set of all transactions within a specific community $c in C$. Let $B_c$ represent the set of all unique bridges utilized in community $c$, and let $"bridge"(t)$ denote the bridge used by transaction $t$.

First, we calculate the proportion of transactions utilizing the most frequent bridge for a single community $c$, denoted as $P(c)$:
$
  P(c) = ( max_(b in B_c) |{ t in T_c | "bridge"(t) = b }| ) / (|T_c|)
$

Finally, we compute the average of these proportions across all detected communities:
$
  "Average Dominant Bridge Proportion" = 1 / (|C|) sum_(c in C) P(c) "  "
$ <avg_dominant_bridge_proportion>

Applying this to the top 500 communities for each algorithm revealed:
- *SCC:* Dominant bridge proportion of *100.0%*.
- *WCC:* Dominant bridge proportion of *98.24%* (with 57 communities using at least one non-dominant bridge).
- *Louvain:* Dominant bridge proportion of *93.23%* (with 194 communities using non-dominant bridges).

These results confirm that SCC possesses the lowest false-positive rate, successfully isolating tightly bounded, single-bridge volume loops without blending in organic multi-bridge routing hubs. This refutes the notion that artificial volume manipulation spreads across multiple platforms simultaneously; manipulators instead isolate their capital inside a single protocol to optimize yield or farm specific campaigns.

== Advanced Security Analytics

=== Sybil Node Detection
Sybil attacks involve a single entity creating an array of pseudonymous nodes to spoof identity or dominate network authority @Iqbal:2021. In the cross-chain context, Sybil behavior is exposed by capturing extreme Fan-in and Fan-out topological patterns. Graph profiles were generated mapping individual node degrees against their aggregate USD value. Honest accounts show a highly distributed, linear correlation between their counterparty counts and total volume. Conversely, Sybil nodes stand out as sharp outliers, showing thousands of distinct cross-chain connections processing negligible or perfectly fixed token amounts, or concentrating massive multi-million dollar volume into highly constrained single-address endpoints.

=== Wash Trading Cycle Calculations
Wash trading is characterized by high-volume, rapid-succession transactions executed to create a false illusion of liquidity or market depth @Cong:2023. We isolated wash trading networks by executing cypher queries that detect directional transaction cycles meeting three parameters: high transaction volume, minimal net USD value loss across the cycle, and tight temporal execution windows. The algorithmic sweep captured extensive cyclic structures, where the average internal volume of detected wash-trading cycles was *#num[6017902] USD*. These represent short-lived, highly automated scripts that run for brief intervals before tearing down.

=== Smurfing and Structuring Detection
Smurfing (or structuring) is a prominent money laundering technique where a large sum of capital is divided into smaller, less conspicuous transactions to evade threshold-based compliance detection @Thommandru:2023. In the CCTX environment, structuring involves routing multiple transactions with uniform amounts from a single origin address to a single destination address within tight temporal windows.

We designed a Cypher query to isolate potential smurfing behavior based on four heuristic filters:
- *Minimum Transactions:* At least 5 transfers between the same source and destination address pair.
- *Temporal Window:* An execution window of under 1 hour (3,600 seconds) between the first and last transfer.
- *Coefficient of Variation (CV):* A threshold of $"CV" <= 0.15$ on transfer amounts to filter for highly uniform values.
- *Minimum Aggregate Value:* A total transfer value of at least #num[10000] USD to focus on economically significant laundering.

The heuristic sweep captured exactly *100 high-confidence smurfing patterns* (capped due to computational search limits). Within the flagged structuring clusters:
- The size of the transaction groups ranged from a minimum of 10 to a maximum of *120* transfers, with a mean of *22.77* transactions per cluster.
- Financial volumes were substantial, with the largest isolated cluster moving exactly *15.00 million USD*. The median structuring cluster moved *35,669.84 USD*, while the mean stood at *248,963.02 USD*.
- Structuring speed was highly rapid: the average time elapsed between the first and last transaction in a cluster was only *27.3 minutes* (median of *26.4 minutes*).

These metrics highlight that cross-chain smurfing is highly automated, utilizing programmatic scripts to execute dozens of uniform-value transfers within minutes across Layer-2 rollups.

=== Phishing and Fast Drainage Mapping
A critical threat vector in Web3 involves wallet-draining phishing scripts, where compromised private keys or signatures cause an immediate asset flight. Because drainers seek to evade local network blacklists, they immediately route stolen capital across bridges to alternate networks. We tracked fast drainage patterns by filtering for nodes experiencing an incoming transaction followed immediately by an absolute liquidation transfer via a cross-chain bridge to a new address within a sub-5-minute window.

The distribution of these patterns across destination target networks reveals a severe imbalance. The premier target for potential fast drainage behavior was *Linea, containing over 600 isolated drainage instances*, followed by *Ethereum with approximately 50 patterns*. This indicates a pronounced architectural or operational preference by malicious drainer networks for specific Layer-2 destination environments during this period.

= Conclusion & Future Work
InteropPatterns successfully extracts and decodes raw blockchain events directly from nodes, establishing a robust graph data architecture to evaluate cross-chain security. By mapping over 11.28 million transactions, our unsupervised graph analytics exposed the structural characteristics of cross-chain misbehavior. We demonstrated that cross-chain mixing paths can be programmatically traced across dozens of hops, and that synthetic volume inflation is highly concentrated within single-bridge boundaries. Furthermore, topological features successfully isolated automated wash-trading cycles and flagged Linea as a major recipient of phishing drainage flows.

Future extensions of this work include integrating supervised machine learning classifiers to complement these heuristic baselines and deploying real-time stream processing engines to intercept illicit cross-chain flows as they hit the mempool.
