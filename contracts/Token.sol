pragma solidity 0.7.0;

import "./IERC20.sol";
import "./IMintableToken.sol";
import "./IDividends.sol";
import "./SafeMath.sol";

contract Token is IERC20, IMintableToken, IDividends {
  // ------------------------------------------ //
  // ----- BEGIN: DO NOT EDIT THIS SECTION ---- //
  // ------------------------------------------ //
  using SafeMath for uint256;
  uint256 public totalSupply;
  uint256 public decimals = 18;
  string public name = "Test token";
  string public symbol = "TEST";
  mapping (address => uint256) public balanceOf;
  // ------------------------------------------ //
  // ----- END: DO NOT EDIT THIS SECTION ------ //  
  // ------------------------------------------ //

  // holder tracking
  address[] public holders;
  mapping(address => uint256) public holderIndex;

  // ERC20 allowances
  mapping(address => mapping(address => uint256)) public allowances;

  // dividends
  mapping(address => uint256) public dividends;

  // IERC20

  function allowance(address owner, address spender) external view override returns (uint256) {
    return allowances[owner][spender];
  }

  function transfer(address to, uint256 value) external override returns (bool) {
    require(balanceOf[msg.sender] >= value, "insufficient balance");

    balanceOf[msg.sender] = balanceOf[msg.sender].sub(value);
    balanceOf[to] = balanceOf[to].add(value);

    _updateHolder(msg.sender);
    _updateHolder(to);

    return true;
  }

  function approve(address spender, uint256 value) external override returns (bool) {
    allowances[msg.sender][spender] = value;
    return true;
  }

  function transferFrom(address from, address to, uint256 value) external override returns (bool) {
    require(allowances[from][msg.sender] >= value, "insufficient allowance");
    require(balanceOf[from] >= value, "insufficient balance");

    allowances[from][msg.sender] = allowances[from][msg.sender].sub(value);
    balanceOf[from] = balanceOf[from].sub(value);
    balanceOf[to] = balanceOf[to].add(value);

    _updateHolder(from);
    _updateHolder(to);

    return true;
  }

  // IMintableToken

  function mint() external payable override {
    require(msg.value > 0, "must send ETH");

    balanceOf[msg.sender] = balanceOf[msg.sender].add(msg.value);
    totalSupply = totalSupply.add(msg.value);

    _updateHolder(msg.sender);
  }

  function burn(address payable dest) external override {
    uint256 bal = balanceOf[msg.sender];
    require(bal > 0, "no balance");

    balanceOf[msg.sender] = 0;
    totalSupply = totalSupply.sub(bal);

    _removeHolder(msg.sender);

    dest.transfer(bal);
  }

  // IDividends

  function getNumTokenHolders() external view override returns (uint256) {
    return holders.length;
  }

  function getTokenHolder(uint256 index) external view override returns (address) {
    if (index == 0 || index > holders.length) {
      return address(0);
    }
    return holders[index.sub(1)];
  }

  function recordDividend() external payable override {
    require(msg.value > 0, "no dividend");
    require(totalSupply > 0, "no supply");

    uint256 n = holders.length;
    for (uint256 i = 0; i < n; i = i.add(1)) {
      address h = holders[i];
      dividends[h] = dividends[h].add(msg.value.mul(balanceOf[h]).div(totalSupply));
    }
  }

  function getWithdrawableDividend(address payee) external view override returns (uint256) {
    return dividends[payee];
  }

  function withdrawDividend(address payable dest) external override {
    uint256 amount = dividends[msg.sender];
    require(amount > 0, "no dividend");

    dividends[msg.sender] = 0;

    dest.transfer(amount);
  }

  // internal helpers

  function _addHolder(address a) internal {
    if (holderIndex[a] == 0) {
      holders.push(a);
      holderIndex[a] = holders.length;
    }
  }

  function _removeHolder(address a) internal {
    uint256 idx = holderIndex[a];
    if (idx == 0) {
      return;
    }

    uint256 lastIdx = holders.length;
    if (idx != lastIdx) {
      address last = holders[lastIdx.sub(1)];
      holders[idx.sub(1)] = last;
      holderIndex[last] = idx;
    }

    holders.pop();
    holderIndex[a] = 0;
  }

  function _updateHolder(address a) internal {
    if (balanceOf[a] > 0) {
      _addHolder(a);
    } else {
      _removeHolder(a);
    }
  }
}