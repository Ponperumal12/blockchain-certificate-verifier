import type { HardhatUserConfig } from "hardhat/config";
import toolboxPlugin from "@nomicfoundation/hardhat-toolbox-mocha-ethers";

const rawPrivateKey = "YOUR_PRIVATE_KEY_HERE";

const PRIVATE_KEY = rawPrivateKey.startsWith("0x") ? rawPrivateKey : `0x${rawPrivateKey}`;

const config: HardhatUserConfig = {
  plugins: [toolboxPlugin],
  solidity: "0.8.20",
  networks: {
    amoy: {
      type: "http",
      url: "https://rpc-amoy.polygon.technology",
      accounts: PRIVATE_KEY ? [PRIVATE_KEY] : [],
    },
  },
};

export default config;
